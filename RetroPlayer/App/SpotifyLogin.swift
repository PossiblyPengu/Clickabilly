import AuthenticationServices
import CryptoKit
import Security
import UIKit

struct LoginSetupError: LocalizedError {
    var errorDescription: String? { "Add your Spotify Client ID in SpotifyConfig.swift first." }
}

/// Keeps the Spotify tokens in the iPhone's keychain.
struct KeychainStore: TokenStore {
    private var query: [String: Any] {
        [kSecClass as String: kSecClassGenericPassword,
         kSecAttrService as String: "RetroPlayer.Spotify",
         kSecAttrAccount as String: "tokens"]
    }

    func load() -> SpotifyTokens? {
        var search = query
        search[kSecReturnData as String] = true
        var result: CFTypeRef?
        guard SecItemCopyMatching(search as CFDictionary, &result) == errSecSuccess,
              let data = result as? Data else { return nil }
        return try? JSONDecoder().decode(SpotifyTokens.self, from: data)
    }

    func save(_ tokens: SpotifyTokens?) {
        SecItemDelete(query as CFDictionary)
        guard let tokens, let data = try? JSONEncoder().encode(tokens) else { return }
        var item = query
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        SecItemAdd(item as CFDictionary, nil)
    }
}

@MainActor
final class SpotifyLogin: NSObject, ASWebAuthenticationPresentationContextProviding {
    private static let transport: Transport = { request in
        let (data, response) = try await URLSession.shared.data(for: request)
        guard let http = response as? HTTPURLResponse else { throw URLError(.badServerResponse) }
        return (data, http)
    }

    private let store = KeychainStore()
    private let auth: SpotifyAuth
    private var session: ASWebAuthenticationSession?

    override init() {
        auth = SpotifyAuth(clientID: SpotifyConfig.clientID, store: store, transport: Self.transport)
        super.init()
    }

    /// The service from an earlier sign-in, if there is one.
    var savedService: MusicService? {
        guard !SpotifyConfig.clientID.isEmpty, store.load() != nil else { return nil }
        return makeService()
    }

    private func makeService() -> MusicService {
        SpotifyService(auth: auth, transport: Self.transport)
    }

    func signIn() async throws -> MusicService {
        guard !SpotifyConfig.clientID.isEmpty else { throw LoginSetupError() }
        let verifier = SpotifyAuth.randomString()
        let state = SpotifyAuth.randomString(length: 24)
        let challenge = SpotifyAuth.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))
        let url = auth.authorizeURL(challenge: challenge, state: state)

        let callback: URL = try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(url: url, callbackURLScheme: "retroplayer-login") { url, error in
                if let url {
                    continuation.resume(returning: url)
                } else if (error as? ASWebAuthenticationSessionError)?.code == .canceledLogin {
                    continuation.resume(throwing: CancellationError())
                } else {
                    continuation.resume(throwing: error ?? URLError(.unknown))
                }
            }
            session.presentationContextProvider = self
            self.session = session
            session.start()
        }
        session = nil
        try await auth.finishSignIn(callback: callback, verifier: verifier, state: state)
        return makeService()
    }

    func signOut() async { await auth.signOut() }

    func presentationAnchor(for session: ASWebAuthenticationSession) -> ASPresentationAnchor {
        UIApplication.shared.connectedScenes
            .compactMap { ($0 as? UIWindowScene)?.keyWindow }
            .first ?? ASPresentationAnchor()
    }
}
