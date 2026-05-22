import Foundation
import AuthenticationServices
import CryptoKit
import UIKit

/// Gmail OAuth 2.0 PKCE flow. Uses `ASWebAuthenticationSession` for the
/// authorization step — Apple's system-provided web session that shows
/// Google's consent screen and returns the auth code back to our app via the
/// custom URL scheme `com.atrium.brevity://oauth/callback`.
///
/// The client ID is injected at build time from a `BREVITY_GMAIL_CLIENT_ID`
/// secrets file (Phase 5 task) — never hardcoded.
@MainActor
final class GmailOAuth: NSObject {

    enum OAuthError: Error, Equatable {
        case userCancelled
        case missingCode
        case tokenExchangeFailed(String)
        case missingClientID
        case malformedResponse
    }

    private let clientID: String
    private let redirectURI = "com.atrium.brevity://oauth/callback"
    private let scopes = [
        "https://mail.google.com/",
        "https://www.googleapis.com/auth/userinfo.email",
    ]
    private var session: ASWebAuthenticationSession?

    init(clientID: String) {
        self.clientID = clientID
    }

    /// Run the PKCE-protected authorization flow. Returns the email + tokens.
    func authenticate() async throws -> (email: String, tokens: OAuthTokens) {
        guard !clientID.isEmpty else { throw OAuthError.missingClientID }

        let verifier = makeCodeVerifier()
        let challenge = makeCodeChallenge(verifier: verifier)
        let state = UUID().uuidString

        let authURL = buildAuthorizeURL(challenge: challenge, state: state)
        let callback = try await runWebSession(url: authURL)

        guard let comps = URLComponents(url: callback, resolvingAgainstBaseURL: false),
              let code = comps.queryItems?.first(where: { $0.name == "code" })?.value,
              comps.queryItems?.first(where: { $0.name == "state" })?.value == state else {
            throw OAuthError.missingCode
        }

        let exchange = try await exchangeCodeForTokens(code: code, verifier: verifier)
        let email = try await fetchUserEmail(accessToken: exchange.accessToken)
        return (email, exchange)
    }

    /// Exchange a refresh token for a fresh access token. Called when the
    /// stored access token is expired.
    func refresh(refreshToken: String) async throws -> OAuthTokens {
        var components = URLComponents(string: "https://oauth2.googleapis.com/token")!
        components.queryItems = nil
        var request = URLRequest(url: components.url!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "client_id=\(clientID)",
            "refresh_token=\(refreshToken)",
            "grant_type=refresh_token",
        ].joined(separator: "&")
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw OAuthError.tokenExchangeFailed(text)
        }
        return try parseTokenResponse(data: data, fallbackRefresh: refreshToken)
    }

    // MARK: - Helpers

    private func runWebSession(url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { (c: CheckedContinuation<URL, any Error>) in
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: "com.atrium.brevity"
            ) { callback, error in
                if let callback {
                    c.resume(returning: callback)
                } else if let error = error as? ASWebAuthenticationSessionError, error.code == .canceledLogin {
                    c.resume(throwing: OAuthError.userCancelled)
                } else {
                    c.resume(throwing: error ?? OAuthError.missingCode)
                }
            }
            session.presentationContextProvider = self
            session.prefersEphemeralWebBrowserSession = true
            self.session = session
            session.start()
        }
    }

    private func buildAuthorizeURL(challenge: String, state: String) -> URL {
        var components = URLComponents(string: "https://accounts.google.com/o/oauth2/v2/auth")!
        components.queryItems = [
            URLQueryItem(name: "client_id", value: clientID),
            URLQueryItem(name: "redirect_uri", value: redirectURI),
            URLQueryItem(name: "response_type", value: "code"),
            URLQueryItem(name: "scope", value: scopes.joined(separator: " ")),
            URLQueryItem(name: "code_challenge", value: challenge),
            URLQueryItem(name: "code_challenge_method", value: "S256"),
            URLQueryItem(name: "access_type", value: "offline"),
            URLQueryItem(name: "prompt", value: "consent"),
            URLQueryItem(name: "state", value: state),
        ]
        return components.url!
    }

    private func exchangeCodeForTokens(code: String, verifier: String) async throws -> OAuthTokens {
        var request = URLRequest(url: URL(string: "https://oauth2.googleapis.com/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let body = [
            "client_id=\(clientID)",
            "code=\(code)",
            "code_verifier=\(verifier)",
            "redirect_uri=\(redirectURI)",
            "grant_type=authorization_code",
        ].joined(separator: "&")
        request.httpBody = body.data(using: .utf8)

        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            let text = String(data: data, encoding: .utf8) ?? ""
            throw OAuthError.tokenExchangeFailed(text)
        }
        return try parseTokenResponse(data: data, fallbackRefresh: "")
    }

    private func parseTokenResponse(data: Data, fallbackRefresh: String) throws -> OAuthTokens {
        struct Response: Decodable {
            let access_token: String
            let expires_in: Int
            let refresh_token: String?
            let token_type: String
        }
        let decoded = try JSONDecoder().decode(Response.self, from: data)
        return OAuthTokens(
            accessToken: decoded.access_token,
            refreshToken: decoded.refresh_token ?? fallbackRefresh,
            expiresAt: Date().addingTimeInterval(TimeInterval(decoded.expires_in)),
            tokenType: decoded.token_type
        )
    }

    private func fetchUserEmail(accessToken: String) async throws -> String {
        var request = URLRequest(url: URL(string: "https://www.googleapis.com/oauth2/v3/userinfo")!)
        request.setValue("Bearer \(accessToken)", forHTTPHeaderField: "Authorization")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
              let email = json["email"] as? String else {
            throw OAuthError.malformedResponse
        }
        return email
    }

    // MARK: - PKCE

    private func makeCodeVerifier() -> String {
        let bytes = (0..<32).map { _ in UInt8.random(in: 0...255) }
        return Data(bytes).base64URLEncodedString()
    }

    private func makeCodeChallenge(verifier: String) -> String {
        let hash = SHA256.hash(data: Data(verifier.utf8))
        return Data(hash).base64URLEncodedString()
    }
}

@MainActor
extension GmailOAuth: ASWebAuthenticationPresentationContextProviding {
    nonisolated func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        // AuthenticationServices calls this on the main thread, so it's safe to
        // hop onto MainActor and grab the active key window. If no scene is
        // foreground we return an empty anchor — ASWebAuthenticationSession
        // tolerates this by falling back to the system-default presentation.
        MainActor.assumeIsolated {
            let scene = UIApplication.shared.connectedScenes
                .compactMap { $0 as? UIWindowScene }
                .first(where: { $0.activationState == .foregroundActive })
            return scene?.keyWindow ?? ASPresentationAnchor()
        }
    }
}

extension Data {
    fileprivate func base64URLEncodedString() -> String {
        base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}
