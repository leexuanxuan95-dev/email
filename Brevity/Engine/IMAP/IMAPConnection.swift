import Foundation
import Network

/// Async/await wrapper around `NWConnection` for IMAP. Owns one TLS connection
/// to one server. Caller drives the protocol via `send(_:)` and `receive()`.
///
/// All work runs on a serial queue so the parser sees bytes in arrival order
/// without locking.
actor IMAPConnection {

    enum ConnectionError: Error, Equatable {
        case alreadyConnected
        case notConnected
        case cancelled
        case sendFailed(String)
        case receiveFailed(String)
        case timeout
        case tlsHandshakeFailed
    }

    private let host: String
    private let port: Int
    private let useTLS: Bool
    private var connection: NWConnection?
    private let parser = IMAPResponseParser()

    init(host: String, port: Int = 993, useTLS: Bool = true) {
        self.host = host
        self.port = port
        self.useTLS = useTLS
    }

    func connect() async throws {
        guard connection == nil else { throw ConnectionError.alreadyConnected }

        let parameters: NWParameters
        if useTLS {
            parameters = .tls
        } else {
            parameters = .tcp
        }
        parameters.allowFastOpen = false
        // 30s connect timeout — IMAP IDLE will hold long connections but the
        // initial TLS handshake should not take longer than this.
        if let tcp = parameters.defaultProtocolStack.transportProtocol as? NWProtocolTCP.Options {
            tcp.connectionTimeout = 30
            tcp.enableKeepalive = true
            tcp.keepaliveIdle = 60
            tcp.keepaliveInterval = 30
            tcp.keepaliveCount = 3
        }

        guard let nwPort = NWEndpoint.Port(rawValue: UInt16(port)) else {
            throw ConnectionError.sendFailed("invalid port")
        }
        let conn = NWConnection(host: NWEndpoint.Host(host), port: nwPort, using: parameters)
        connection = conn

        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
            conn.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    c.resume()
                case .failed(let error):
                    c.resume(throwing: ConnectionError.sendFailed(error.localizedDescription))
                case .cancelled:
                    c.resume(throwing: ConnectionError.cancelled)
                default:
                    break
                }
            }
            conn.start(queue: .global(qos: .userInitiated))
        }
        // Drop the state handler after ready — subsequent state changes are
        // observed via send/receive completion handlers instead.
        conn.stateUpdateHandler = nil
    }

    func disconnect() {
        connection?.cancel()
        connection = nil
    }

    func send(_ lines: [IMAPLine]) async throws {
        guard let connection else { throw ConnectionError.notConnected }
        for line in lines {
            switch line {
            case .text(let s):
                let payload = (s + "\r\n").data(using: .utf8) ?? Data()
                try await rawSend(payload, on: connection)
            case .literal(let data):
                try await rawSend(data, on: connection)
                try await rawSend(Data([0x0D, 0x0A]), on: connection)
            }
        }
    }

    private func rawSend(_ data: Data, on connection: NWConnection) async throws {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in
            connection.send(content: data, completion: .contentProcessed { error in
                if let error {
                    c.resume(throwing: ConnectionError.sendFailed(error.localizedDescription))
                } else {
                    c.resume()
                }
            })
        }
    }

    /// Receive one parsed `Line`. Blocks (suspending) until enough bytes arrive
    /// to form a full line including any trailing literals.
    func receiveLine(timeout: TimeInterval = 30) async throws -> IMAPResponseParser.Line {
        if let line = parser.nextLine() { return line }
        guard let connection else { throw ConnectionError.notConnected }

        // Receive in a loop until parser has a complete line.
        while true {
            let chunk = try await withCheckedThrowingContinuation { (c: CheckedContinuation<Data, any Error>) in
                connection.receive(minimumIncompleteLength: 1, maximumLength: 64 * 1024) { data, _, isComplete, error in
                    if let error {
                        c.resume(throwing: ConnectionError.receiveFailed(error.localizedDescription))
                        return
                    }
                    if let data, !data.isEmpty {
                        c.resume(returning: data)
                    } else if isComplete {
                        c.resume(throwing: ConnectionError.receiveFailed("connection closed"))
                    } else {
                        c.resume(returning: Data())
                    }
                }
            }
            parser.feed(chunk)
            if let line = parser.nextLine() { return line }
        }
    }

    /// Drain server messages until a tagged response with the given tag
    /// arrives. Returns the tagged status and all untagged messages seen.
    func awaitTagged(_ tag: String) async throws -> (status: IMAPStatus, text: String, untagged: [IMAPUntagged]) {
        var untagged: [IMAPUntagged] = []
        while true {
            let line = try await receiveLine()
            let response = IMAPResponseClassifier.classify(line)
            switch response {
            case .untagged(let u):
                untagged.append(u)
            case .tagged(let t, let status, let text) where t == tag:
                return (status, text, untagged)
            case .tagged, .continuationRequest, .unknown:
                continue
            }
        }
    }
}
