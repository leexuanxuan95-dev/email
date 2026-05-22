import Foundation

/// High-level IMAP client built on `IMAPConnection`. Methods return strongly-
/// typed results; protocol-level work (tag generation, response classification)
/// is hidden.
///
/// One client instance corresponds to one mailbox account. Concurrency is
/// serialized inside the underlying `IMAPConnection` actor.
actor IMAPClient {

    enum ClientError: Error, Equatable {
        case notLoggedIn
        case authenticationFailed(String)
        case selectFailed(String)
        case commandFailed(String)
    }

    private let connection: IMAPConnection
    private var tagCounter: UInt64 = 0
    private(set) var isLoggedIn = false
    private(set) var capabilities: Set<String> = []
    private(set) var selectedMailbox: String?

    init(host: String, port: Int = 993, useTLS: Bool = true) {
        self.connection = IMAPConnection(host: host, port: port, useTLS: useTLS)
    }

    func connect() async throws {
        try await connection.connect()
        // Greeting line, often: `* OK [CAPABILITY IMAP4rev1 ...] Gmail ready`
        let line = try await connection.receiveLine()
        let response = IMAPResponseClassifier.classify(line)
        if case .untagged(let u) = response, case .capability(let caps) = u {
            self.capabilities = Set(caps.map { $0.uppercased() })
        }
    }

    func disconnect() async {
        await connection.disconnect()
        isLoggedIn = false
        selectedMailbox = nil
    }

    // MARK: - Auth

    func loginPassword(username: String, password: String) async throws {
        let tag = nextTag()
        try await connection.send(IMAPCommands.login(tag: tag, username: username, password: password))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else {
            throw ClientError.authenticationFailed(result.text)
        }
        isLoggedIn = true
        try await refreshCapabilities()
    }

    func loginXOAUTH2(email: String, accessToken: String) async throws {
        let tag = nextTag()
        try await connection.send(IMAPCommands.xoauth2(tag: tag, email: email, accessToken: accessToken))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else {
            throw ClientError.authenticationFailed(result.text)
        }
        isLoggedIn = true
        try await refreshCapabilities()
    }

    private func refreshCapabilities() async throws {
        let tag = nextTag()
        try await connection.send(IMAPCommands.capability(tag: tag))
        let result = try await connection.awaitTagged(tag)
        for u in result.untagged {
            if case .capability(let caps) = u {
                self.capabilities = Set(caps.map { $0.uppercased() })
            }
        }
    }

    // MARK: - Mailboxes

    func listMailboxes(reference: String = "", pattern: String = "*") async throws -> [IMAPMailbox] {
        guard isLoggedIn else { throw ClientError.notLoggedIn }
        let tag = nextTag()
        try await connection.send(IMAPCommands.list(tag: tag, reference: reference, mailbox: pattern))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else {
            throw ClientError.commandFailed(result.text)
        }
        return result.untagged.compactMap { u in
            if case .list(let attrs, let delim, let name) = u {
                return IMAPMailbox(name: name, delimiter: delim, attributes: attrs)
            }
            return nil
        }
    }

    func select(mailbox: String) async throws -> Int {
        guard isLoggedIn else { throw ClientError.notLoggedIn }
        let tag = nextTag()
        try await connection.send(IMAPCommands.select(tag: tag, mailbox: mailbox))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else {
            throw ClientError.selectFailed(result.text)
        }
        selectedMailbox = mailbox
        var count = 0
        for u in result.untagged {
            if case .exists(let n) = u { count = n }
        }
        return count
    }

    // MARK: - Search

    func uidSearch(criteria: String) async throws -> [Int] {
        guard isLoggedIn else { throw ClientError.notLoggedIn }
        let tag = nextTag()
        try await connection.send(IMAPCommands.uidSearch(tag: tag, criteria: criteria))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
        for u in result.untagged {
            if case .search(let nums) = u { return nums }
        }
        return []
    }

    // MARK: - Fetch

    func fetchHeaders(uids: [Int]) async throws -> [IMAPFetchedHeader] {
        guard !uids.isEmpty else { return [] }
        let range = uids.map(String.init).joined(separator: ",")
        let tag = nextTag()
        try await connection.send(IMAPCommands.uidFetchHeaders(tag: tag, uidRange: range))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
        return result.untagged.compactMap { u -> IMAPFetchedHeader? in
            guard case .fetch(let uid, let attrs, let literals) = u, let uid else { return nil }
            return IMAPFetchedHeader(uid: uid, attributes: attrs, literals: literals)
        }
    }

    func fetchFullMessage(uid: Int) async throws -> Data? {
        let tag = nextTag()
        try await connection.send(IMAPCommands.uidFetchFullBody(tag: tag, uid: uid))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
        for u in result.untagged {
            if case .fetch(let fetchedUid, _, let literals) = u,
               fetchedUid == uid,
               let first = literals.first {
                return first
            }
        }
        return nil
    }

    // MARK: - Flags / move

    func markSeen(uid: Int) async throws {
        let tag = nextTag()
        try await connection.send(IMAPCommands.uidStoreFlags(tag: tag, uid: uid, addFlags: ["\\Seen"], removeFlags: []))
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
    }

    func markStarred(uid: Int, starred: Bool) async throws {
        let tag = nextTag()
        let cmd = IMAPCommands.uidStoreFlags(
            tag: tag,
            uid: uid,
            addFlags: starred ? ["\\Flagged"] : [],
            removeFlags: starred ? [] : ["\\Flagged"]
        )
        try await connection.send(cmd)
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
    }

    func move(uid: Int, toMailbox: String) async throws {
        let tag = nextTag()
        if capabilities.contains("MOVE") {
            try await connection.send(IMAPCommands.uidMove(tag: tag, uid: uid, mailbox: toMailbox))
        } else {
            // Fallback: COPY + STORE \Deleted + EXPUNGE
            try await connection.send(IMAPCommands.uidCopy(tag: tag, uid: uid, mailbox: toMailbox))
            let copyResult = try await connection.awaitTagged(tag)
            guard copyResult.status == .OK else { throw ClientError.commandFailed(copyResult.text) }
            let storeTag = nextTag()
            try await connection.send(IMAPCommands.uidStoreFlags(tag: storeTag, uid: uid, addFlags: ["\\Deleted"], removeFlags: []))
            _ = try await connection.awaitTagged(storeTag)
            let expungeTag = nextTag()
            try await connection.send(IMAPCommands.expunge(tag: expungeTag))
            _ = try await connection.awaitTagged(expungeTag)
            return
        }
        let result = try await connection.awaitTagged(tag)
        guard result.status == .OK else { throw ClientError.commandFailed(result.text) }
    }

    func logout() async throws {
        let tag = nextTag()
        try await connection.send(IMAPCommands.logout(tag: tag))
        _ = try? await connection.awaitTagged(tag)
        isLoggedIn = false
    }

    // MARK: - Tags

    private func nextTag() -> String {
        tagCounter &+= 1
        return "A\(String(format: "%04d", tagCounter))"
    }
}

struct IMAPMailbox: Equatable, Sendable {
    var name: String
    var delimiter: String?
    var attributes: [String]

    var isInbox: Bool { name.uppercased() == "INBOX" }
    var canSelect: Bool { !attributes.contains(where: { $0.lowercased() == "\\noselect" }) }
}

struct IMAPFetchedHeader: Equatable, Sendable {
    var uid: Int
    var attributes: [String: String]
    var literals: [Data]

    var rawHeader: Data? { literals.first }
}
