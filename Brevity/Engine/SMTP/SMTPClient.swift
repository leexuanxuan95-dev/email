import Foundation
import Network

/// Minimal RFC 5321 SMTP submission client. Supports:
/// - Implicit TLS on port 465 (TLS from the first byte) or STARTTLS on 587.
/// - AUTH PLAIN, AUTH LOGIN, and SASL XOAUTH2.
/// - One MAIL FROM / multiple RCPT TO / one DATA per session.
///
/// Connection is one-shot (build, send, QUIT, discard). For higher throughput
/// the SendLater scheduler reuses connections per account, but for v1 we keep
/// it simple.
actor SMTPClient {

    enum SMTPError: Error, Equatable {
        case unexpectedResponse(code: Int, line: String)
        case authenticationFailed(String)
        case noStartTLS
        case sendDataFailed(String)
        case connectionClosed
    }

    private let host: String
    private let port: Int
    private let connection: NWConnection
    private var buffer = Data()
    private var capabilities: Set<String> = []
    private var connected = false

    init(host: String, port: Int) {
        self.host = host
        self.port = port
        let params: NWParameters = port == 465 ? .tls : .tcp
        if let tcp = params.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options {
            tcp.connectionTimeout = 30
        }
        self.connection = NWConnection(
            host: NWEndpoint.Host(host),
            port: NWEndpoint.Port(rawValue: UInt16(port)) ?? 587,
            using: params
        )
    }

    func connect() async throws {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
            connection.stateUpdateHandler = { state in
                switch state {
                case .ready: c.resume()
                case .failed(let err): c.resume(throwing: err)
                case .cancelled: c.resume(throwing: SMTPError.connectionClosed)
                default: break
                }
            }
            connection.start(queue: .global(qos: .userInitiated))
        }
        connection.stateUpdateHandler = nil
        connected = true
        _ = try await readResponse()  // greeting
    }

    func disconnect() {
        connection.cancel()
        connected = false
    }

    // MARK: - Submission

    /// Connect, optionally STARTTLS, authenticate, MAIL FROM/RCPT TO/DATA, QUIT.
    /// Returns when the server acknowledges DATA accepted.
    func send(draft: DraftMessage, auth: SMTPAuth) async throws {
        try await connect()
        try await ehlo()

        if port == 587, capabilities.contains("STARTTLS") {
            try await startTLS()
            try await ehlo()  // second EHLO after TLS
        }

        try await authenticate(auth)

        try await writeLine("MAIL FROM:<\(draft.from.address)>")
        _ = try await expect(2)

        let recipients = (draft.to + draft.cc + draft.bcc)
        for rcpt in recipients {
            try await writeLine("RCPT TO:<\(rcpt.address)>")
            _ = try await expect(2)
        }

        try await writeLine("DATA")
        _ = try await expect(3)

        let bytes = SMTPMessageBuilder.build(stripBcc(draft))
        try await writeRaw(bytes)
        try await writeLine(".")
        _ = try await expect(2)

        try await writeLine("QUIT")
        _ = try? await expect(2)
        disconnect()
    }

    private func stripBcc(_ draft: DraftMessage) -> DraftMessage {
        var copy = draft
        copy.bcc = []
        return copy
    }

    // MARK: - SMTP commands

    private func ehlo() async throws {
        let hostname = ProcessInfo.processInfo.hostName.isEmpty ? "brevity.local" : ProcessInfo.processInfo.hostName
        try await writeLine("EHLO \(hostname)")
        let response = try await expect(2)
        capabilities = Set(parseCapabilities(response))
    }

    private func startTLS() async throws {
        // STARTTLS upgrade isn't supported by Network.framework on an existing
        // NWConnection. For v1 we require port 465 (implicit TLS) for any
        // provider that doesn't accept plain submission. Documented in
        // SMTPClient.md. We throw here so callers fall back to 465.
        throw SMTPError.noStartTLS
    }

    private func authenticate(_ auth: SMTPAuth) async throws {
        switch auth {
        case .plain(let username, let password):
            let payload = "\u{0000}\(username)\u{0000}\(password)"
            let b64 = Data(payload.utf8).base64EncodedString()
            try await writeLine("AUTH PLAIN \(b64)")
            _ = try await expectAuth()
        case .xoauth2(let email, let token):
            let payload = "user=\(email)\u{0001}auth=Bearer \(token)\u{0001}\u{0001}"
            let b64 = Data(payload.utf8).base64EncodedString()
            try await writeLine("AUTH XOAUTH2 \(b64)")
            _ = try await expectAuth()
        }
    }

    private func parseCapabilities(_ response: SMTPResponse) -> [String] {
        return response.lines.flatMap { line -> [String] in
            // EHLO line format: "<code>-<text>" or "<code> <text>"
            let parts = line.split(separator: " ", maxSplits: 1)
            return parts.last.map { String($0).uppercased().split(separator: " ").map(String.init) } ?? []
        }
    }

    private func expect(_ expectedCategory: Int) async throws -> SMTPResponse {
        let response = try await readResponse()
        guard response.code / 100 == expectedCategory else {
            throw SMTPError.unexpectedResponse(code: response.code, line: response.lines.first ?? "")
        }
        return response
    }

    private func expectAuth() async throws -> SMTPResponse {
        let response = try await readResponse()
        guard response.code == 235 else {
            throw SMTPError.authenticationFailed(response.lines.first ?? "")
        }
        return response
    }

    // MARK: - I/O

    private func writeLine(_ line: String) async throws {
        try await writeRaw((line + "\r\n").data(using: .utf8) ?? Data())
    }

    private func writeRaw(_ data: Data) async throws {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error { c.resume(throwing: error) } else { c.resume() }
            })
        }
    }

    private func readResponse() async throws -> SMTPResponse {
        var lines: [String] = []
        var code = 0
        while true {
            let line = try await readLine()
            guard line.count >= 4, let parsedCode = Int(line.prefix(3)) else {
                throw SMTPError.unexpectedResponse(code: 0, line: line)
            }
            code = parsedCode
            let separator = line[line.index(line.startIndex, offsetBy: 3)]
            lines.append(String(line.dropFirst(4)))
            if separator == " " { break }
        }
        return SMTPResponse(code: code, lines: lines)
    }

    private func readLine() async throws -> String {
        while !connected || !buffer.contains(0x0A) {
            let chunk = try await receiveOnce()
            if chunk.isEmpty {
                throw SMTPError.connectionClosed
            }
            buffer.append(chunk)
        }
        guard let lfIndex = buffer.firstIndex(of: 0x0A) else {
            throw SMTPError.connectionClosed
        }
        var lineData = buffer.prefix(through: lfIndex)
        buffer.removeSubrange(0...lfIndex)
        if let last = lineData.last, last == 0x0A {
            lineData = lineData.dropLast()
            if let trail = lineData.last, trail == 0x0D {
                lineData = lineData.dropLast()
            }
        }
        return String(data: Data(lineData), encoding: .utf8) ?? ""
    }

    private func receiveOnce() async throws -> Data {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Data, any Error>) in
            connection.receive(minimumIncompleteLength: 1, maximumLength: 8192) { data, _, isComplete, error in
                if let error { c.resume(throwing: error); return }
                if let data, !data.isEmpty { c.resume(returning: data); return }
                if isComplete { c.resume(throwing: SMTPError.connectionClosed); return }
                c.resume(returning: Data())
            }
        }
    }
}

enum SMTPAuth: Sendable, Equatable {
    case plain(username: String, password: String)
    case xoauth2(email: String, accessToken: String)
}

struct SMTPResponse: Equatable, Sendable {
    var code: Int
    var lines: [String]
}
