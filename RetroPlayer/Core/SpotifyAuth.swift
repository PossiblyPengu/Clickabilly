import Foundation
#if canImport(FoundationNetworking)
import FoundationNetworking
#endif

typealias Transport = @Sendable (URLRequest) async throws -> (Data, HTTPURLResponse)

struct SpotifyTokens: Codable, Equatable, Sendable {
    var access: String
    var refresh: String
    var expires: Date
}

protocol TokenStore: Sendable {
    func load() -> SpotifyTokens?
    func save(_ tokens: SpotifyTokens?)
}

/// Sign-in with Authorization Code + PKCE, which needs no client secret.
actor SpotifyAuth {
    static let redirectURI = "retroplayer-login://callback"
    static let scopes = [
        "playlist-read-private", "playlist-read-collaborative", "user-library-read",
        "user-read-playback-state", "user-modify-playback-state",
    ]

    private let clientID: String
    private let store: TokenStore
    private let transport: Transport
    private var tokens: SpotifyTokens?
    private var refreshing: Task<SpotifyTokens, Error>?

    init(clientID: String, store: TokenStore, transport: @escaping Transport) {
        self.clientID = clientID
        self.store = store
        self.transport = transport
        tokens = store.load()
    }

    nonisolated static func randomString(length: Int = 64) -> String {
        let characters = Array("ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789")
        var generator = SystemRandomNumberGenerator()
        return String((0..<length).map { _ in characters.randomElement(using: &generator)! })
    }

    nonisolated static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    nonisolated func authorizeURL(challenge: String, state: String) -> URL {
        var parts = URLComponents(string: "https://accounts.spotify.com/authorize")!
        parts.queryItems = [
            .init(name: "client_id", value: clientID),
            .init(name: "response_type", value: "code"),
            .init(name: "redirect_uri", value: Self.redirectURI),
            .init(name: "scope", value: Self.scopes.joined(separator: " ")),
            .init(name: "code_challenge_method", value: "S256"),
            .init(name: "code_challenge", value: challenge),
            .init(name: "state", value: state),
        ]
        return parts.url!
    }

    func finishSignIn(callback: URL, verifier: String, state: String) async throws {
        let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems ?? []
        let value = { (name: String) in items.first { $0.name == name }?.value }
        guard value("state") == state, let code = value("code") else {
            throw MusicError.forbidden(value("error") ?? "sign-in was not completed")
        }
        setTokens(try await requestTokens([
            "grant_type": "authorization_code", "code": code,
            "redirect_uri": Self.redirectURI, "client_id": clientID, "code_verifier": verifier,
        ], oldRefresh: nil))
    }

    func signOut() { setTokens(nil) }

    /// Returns a usable access token. Pass the token Spotify just rejected to force a refresh.
    func accessToken(rejected: String? = nil) async throws -> String {
        guard let current = tokens else { throw MusicError.signedOut }
        if current.access != rejected, current.expires > Date().addingTimeInterval(60) {
            return current.access
        }
        // Share one refresh: a refresh token can stop working once it has been used.
        if let refreshing { return try await refreshing.value.access }
        let task = Task {
            try await requestTokens([
                "grant_type": "refresh_token", "refresh_token": current.refresh, "client_id": clientID,
            ], oldRefresh: current.refresh)
        }
        refreshing = task
        defer { refreshing = nil }
        do {
            let fresh = try await task.value
            guard tokens == current else { throw MusicError.signedOut } // Signed out meanwhile.
            setTokens(fresh)
            return fresh.access
        } catch MusicError.signedOut {
            if tokens == current { setTokens(nil) }
            throw MusicError.signedOut
        }
    }

    private func setTokens(_ new: SpotifyTokens?) {
        tokens = new
        store.save(new)
    }

    private func requestTokens(_ form: [String: String], oldRefresh: String?) async throws -> SpotifyTokens {
        struct Response: Decodable { var access_token: String; var refresh_token: String?; var expires_in: Double }
        struct Failure: Decodable { var error: String?; var error_description: String? }

        var request = URLRequest(url: URL(string: "https://accounts.spotify.com/api/token")!)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type")
        let allowed = CharacterSet(charactersIn: "abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~")
        request.httpBody = Data(form.map {
            "\($0.key)=\($0.value.addingPercentEncoding(withAllowedCharacters: allowed)!)"
        }.joined(separator: "&").utf8)

        let (data, response) = try await transport(request)
        guard response.statusCode == 200 else {
            let failure = try? JSONDecoder().decode(Failure.self, from: data)
            if failure?.error == "invalid_grant" { throw MusicError.signedOut }
            // Anything else may be temporary or a setup mistake, so keep the stored tokens.
            throw MusicError.http(response.statusCode, failure?.error_description ?? failure?.error ?? "")
        }
        let body = try JSONDecoder().decode(Response.self, from: data)
        guard let refresh = body.refresh_token ?? oldRefresh else {
            throw MusicError.http(200, "No refresh token was returned.")
        }
        return SpotifyTokens(access: body.access_token, refresh: refresh,
                             expires: Date().addingTimeInterval(body.expires_in))
    }
}
