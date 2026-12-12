import Foundation
import AuthenticationServices
import CryptoKit
import UIKit

/// Una playlist de la cuenta de Spotify del usuario.
struct SpotifyPlaylist: Identifiable, Hashable {
    let id: String
    let name: String
    let trackCount: Int
    let imageURL: URL?
}

/// Sincronización con Spotify usando su API oficial y OAuth PKCE.
///
/// No usa client secret: el usuario crea gratis su propia app en
/// developer.spotify.com, pega su Client ID en Ajustes y registra
/// `sound://callback` como Redirect URI. Las playlists se importan
/// emparejando cada canción con la iTunes Search API para poder
/// reproducirla en Sound (vista previa de 30 s, como el resto).
@MainActor
final class SpotifyService: ObservableObject {

    /// Redirect URI que el usuario debe registrar en su app de Spotify.
    static let redirectURI = "sound://callback"
    private static let callbackScheme = "sound"
    private static let scopes = "playlist-read-private playlist-read-collaborative"

    @Published private(set) var isConnected = false
    @Published private(set) var playlists: [SpotifyPlaylist] = []
    @Published private(set) var isBusy = false
    /// Texto de progreso al importar («Importando 12 de 40…»).
    @Published private(set) var importProgress: String?
    /// ID de la playlist que se está importando ahora.
    @Published private(set) var importingPlaylistID: String?
    @Published var errorMessage: String?
    @Published var successMessage: String?

    private var accessToken: String?
    private var refreshToken: String?
    private var tokenExpiry: Date?
    private var clientID: String = ""
    private var authSession: ASWebAuthenticationSession?
    private let presentationProvider = PresentationContextProvider()

    private enum Keys {
        static let accessToken = "sound.spotify.accessToken"
        static let refreshToken = "sound.spotify.refreshToken"
        static let tokenExpiry = "sound.spotify.tokenExpiry"
        static let clientID = "sound.spotify.clientIDUsado"
    }

    enum SpotifyError: LocalizedError {
        case missingClientID
        case cancelled
        case invalidCallback
        case tokenFailed
        case sessionExpired
        case requestFailed(Int)
        case network

        var errorDescription: String? {
            switch self {
            case .missingClientID:
                return "Primero pega tu Client ID de Spotify en Ajustes."
            case .cancelled:
                return "Cancelaste el inicio de sesión de Spotify."
            case .invalidCallback:
                return "Spotify no devolvió un código válido. Inténtalo de nuevo."
            case .tokenFailed:
                return "No se pudo completar la conexión con Spotify. Revisa que el Client ID sea correcto y que registraste sound://callback como Redirect URI."
            case .sessionExpired:
                return "Tu sesión de Spotify caducó. Vuelve a conectar tu cuenta."
            case .requestFailed(let code):
                return "Spotify respondió con un error (\(code)). Inténtalo de nuevo en un momento."
            case .network:
                return "Sin conexión con Spotify. Revisa tu internet."
            }
        }
    }

    init() {
        let defaults = UserDefaults.standard
        accessToken = defaults.string(forKey: Keys.accessToken)
        refreshToken = defaults.string(forKey: Keys.refreshToken)
        clientID = defaults.string(forKey: Keys.clientID) ?? ""
        if let expiry = defaults.object(forKey: Keys.tokenExpiry) as? Date {
            tokenExpiry = expiry
        }
        isConnected = refreshToken != nil
    }

    // MARK: - Conectar / desconectar

    /// Abre el inicio de sesión oficial de Spotify (PKCE) y guarda los tokens.
    func connect(clientID rawClientID: String) async {
        let trimmed = rawClientID.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            errorMessage = SpotifyError.missingClientID.errorDescription
            return
        }

        isBusy = true
        errorMessage = nil
        successMessage = nil
        defer { isBusy = false }

        do {
            let verifier = Self.makeCodeVerifier()
            let challenge = Self.codeChallenge(for: verifier)
            let state = Self.randomString(length: 16)

            var components = URLComponents(string: "https://accounts.spotify.com/authorize")
            components?.queryItems = [
                URLQueryItem(name: "client_id", value: trimmed),
                URLQueryItem(name: "response_type", value: "code"),
                URLQueryItem(name: "redirect_uri", value: Self.redirectURI),
                URLQueryItem(name: "code_challenge_method", value: "S256"),
                URLQueryItem(name: "code_challenge", value: challenge),
                URLQueryItem(name: "scope", value: Self.scopes),
                URLQueryItem(name: "state", value: state)
            ]
            guard let authURL = components?.url else {
                throw SpotifyError.invalidCallback
            }

            let callbackURL = try await authenticate(url: authURL)
            let code = try Self.extractCode(from: callbackURL, expectedState: state)

            clientID = trimmed
            try await exchangeCode(code, verifier: verifier)
            isConnected = true
            successMessage = "Cuenta de Spotify conectada. Ya puedes importar tus playlists."
            await loadPlaylists()
        } catch let error as SpotifyError {
            if case .cancelled = error {
                // Cancelar no es un error que haya que gritar.
                errorMessage = nil
            } else {
                errorMessage = error.errorDescription
            }
        } catch {
            errorMessage = SpotifyError.network.errorDescription
        }
    }

    func disconnect() {
        accessToken = nil
        refreshToken = nil
        tokenExpiry = nil
        playlists = []
        isConnected = false
        successMessage = nil
        let defaults = UserDefaults.standard
        defaults.removeObject(forKey: Keys.accessToken)
        defaults.removeObject(forKey: Keys.refreshToken)
        defaults.removeObject(forKey: Keys.tokenExpiry)
    }

    // MARK: - Playlists

    /// Trae las playlists del usuario (con paginación).
    func loadPlaylists() async {
        guard isConnected else { return }
        isBusy = true
        defer { isBusy = false }

        do {
            var result: [SpotifyPlaylist] = []
            var nextURL: URL? = URL(string: "https://api.spotify.com/v1/me/playlists?limit=50")
            while let url = nextURL {
                let page: PlaylistsPage = try await authorizedGET(url)
                result.append(contentsOf: page.items.map { item in
                    SpotifyPlaylist(
                        id: item.id,
                        name: item.name,
                        trackCount: item.tracks.total,
                        imageURL: item.images?.first.flatMap { URL(string: $0.url) }
                    )
                })
                nextURL = page.next.flatMap { URL(string: $0) }
            }
            playlists = result
        } catch let error as SpotifyError {
            errorMessage = error.errorDescription
        } catch {
            errorMessage = SpotifyError.network.errorDescription
        }
    }

    /// Importa una playlist: trae sus canciones de Spotify y empareja
    /// cada una con la iTunes Search API para poder reproducirla.
    /// Devuelve la playlist local lista para guardar, o nil si falló.
    func importPlaylist(_ playlist: SpotifyPlaylist) async -> LocalPlaylist? {
        guard importingPlaylistID == nil else { return nil }
        importingPlaylistID = playlist.id
        errorMessage = nil
        successMessage = nil
        defer {
            importingPlaylistID = nil
            importProgress = nil
        }

        do {
            let tracks = try await fetchTracks(playlistID: playlist.id)
            guard !tracks.isEmpty else {
                errorMessage = "«\(playlist.name)» no tiene canciones que se puedan importar."
                return nil
            }

            let itunes = iTunesService()
            var matched: [Song] = []
            var seenIDs: Set<Int> = []

            for (index, track) in tracks.enumerated() {
                importProgress = "Emparejando canciones… \(index + 1) de \(tracks.count)"
                let term = "\(track.title) \(track.artist)"
                if let results = try? await itunes.search(term: term, limit: 5),
                   let song = results.first(where: { !seenIDs.contains($0.id) }) {
                    matched.append(song)
                    seenIDs.insert(song.id)
                }
            }

            guard !matched.isEmpty else {
                errorMessage = "No se encontró ninguna canción de «\(playlist.name)» para reproducir."
                return nil
            }

            let notFound = tracks.count - matched.count
            successMessage = notFound > 0
                ? "«\(playlist.name)» importada con \(matched.count) canciones (\(notFound) no se encontraron)."
                : "«\(playlist.name)» importada con \(matched.count) canciones."

            return LocalPlaylist(
                spotifyID: playlist.id,
                name: playlist.name,
                source: "Spotify",
                songs: matched
            )
        } catch let error as SpotifyError {
            errorMessage = error.errorDescription
            return nil
        } catch {
            errorMessage = SpotifyError.network.errorDescription
            return nil
        }
    }

    // MARK: - Canciones de una playlist

    private struct SpotifyTrackInfo {
        let title: String
        let artist: String
    }

    private func fetchTracks(playlistID: String) async throws -> [SpotifyTrackInfo] {
        var result: [SpotifyTrackInfo] = []
        var nextURL: URL? = URL(
            string: "https://api.spotify.com/v1/playlists/\(playlistID)/tracks?limit=100")
        while let url = nextURL {
            let page: TracksPage = try await authorizedGET(url)
            for item in page.items {
                // Los archivos locales y episodios vienen sin track útil.
                guard let track = item.track, !track.name.isEmpty else { continue }
                let artist = track.artists.first?.name ?? ""
                result.append(SpotifyTrackInfo(title: track.name, artist: artist))
            }
            nextURL = page.next.flatMap { URL(string: $0) }
        }
        return result
    }

    // MARK: - HTTP autorizado

    private func authorizedGET<T: Decodable>(_ url: URL) async throws -> T {
        try await refreshTokenIfNeeded()
        guard let token = accessToken else { throw SpotifyError.sessionExpired }

        var request = URLRequest(url: url)
        request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization")

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw SpotifyError.network
        }

        guard let http = response as? HTTPURLResponse else {
            throw SpotifyError.network
        }
        if http.statusCode == 401 {
            throw SpotifyError.sessionExpired
        }
        guard http.statusCode == 200 else {
            throw SpotifyError.requestFailed(http.statusCode)
        }
        return try JSONDecoder().decode(T.self, from: data)
    }

    // MARK: - Tokens (intercambio y refresco)

    private struct TokenResponse: Decodable {
        let accessToken: String
        let refreshToken: String?
        let expiresIn: Int

        enum CodingKeys: String, CodingKey {
            case accessToken = "access_token"
            case refreshToken = "refresh_token"
            case expiresIn = "expires_in"
        }
    }

    private func exchangeCode(_ code: String, verifier: String) async throws {
        let token = try await requestToken(parameters: [
            "grant_type": "authorization_code",
            "code": code,
            "redirect_uri": Self.redirectURI,
            "client_id": clientID,
            "code_verifier": verifier
        ])
        save(token)
    }

    private func refreshTokenIfNeeded() async throws {
        if let expiry = tokenExpiry, expiry.timeIntervalSinceNow > 60,
           accessToken != nil {
            return
        }
        guard let refresh = refreshToken, !clientID.isEmpty else {
            throw SpotifyError.sessionExpired
        }
        do {
            let token = try await requestToken(parameters: [
                "grant_type": "refresh_token",
                "refresh_token": refresh,
                "client_id": clientID
            ])
            save(token)
        } catch {
            disconnect()
            throw SpotifyError.sessionExpired
        }
    }

    private func requestToken(parameters: [String: String]) async throws -> TokenResponse {
        guard let url = URL(string: "https://accounts.spotify.com/api/token") else {
            throw SpotifyError.tokenFailed
        }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/x-www-form-urlencoded",
                         forHTTPHeaderField: "Content-Type")
        request.httpBody = Self.formEncoded(parameters).data(using: .utf8)

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch {
            throw SpotifyError.network
        }
        guard let http = response as? HTTPURLResponse, http.statusCode == 200,
              let token = try? JSONDecoder().decode(TokenResponse.self, from: data) else {
            throw SpotifyError.tokenFailed
        }
        return token
    }

    private func save(_ token: TokenResponse) {
        accessToken = token.accessToken
        if let newRefresh = token.refreshToken {
            refreshToken = newRefresh
        }
        tokenExpiry = Date().addingTimeInterval(TimeInterval(token.expiresIn))

        let defaults = UserDefaults.standard
        defaults.set(accessToken, forKey: Keys.accessToken)
        defaults.set(refreshToken, forKey: Keys.refreshToken)
        defaults.set(tokenExpiry, forKey: Keys.tokenExpiry)
        defaults.set(clientID, forKey: Keys.clientID)
    }

    // MARK: - Sesión web de autenticación

    private func authenticate(url: URL) async throws -> URL {
        try await withCheckedThrowingContinuation { continuation in
            let session = ASWebAuthenticationSession(
                url: url,
                callbackURLScheme: Self.callbackScheme
            ) { callbackURL, error in
                if let callbackURL {
                    continuation.resume(returning: callbackURL)
                } else if let authError = error as? ASWebAuthenticationSessionError,
                          authError.code == .canceledLogin {
                    continuation.resume(throwing: SpotifyError.cancelled)
                } else {
                    continuation.resume(throwing: SpotifyError.invalidCallback)
                }
            }
            session.presentationContextProvider = presentationProvider
            session.prefersEphemeralWebBrowserSession = false
            authSession = session
            if !session.start() {
                continuation.resume(throwing: SpotifyError.invalidCallback)
            }
        }
    }

    private static func extractCode(from callbackURL: URL,
                                    expectedState: String) throws -> String {
        let components = URLComponents(url: callbackURL, resolvingAgainstBaseURL: false)
        let items = components?.queryItems ?? []
        if let error = items.first(where: { $0.name == "error" })?.value {
            throw error == "access_denied" ? SpotifyError.cancelled
                                           : SpotifyError.invalidCallback
        }
        let state = items.first(where: { $0.name == "state" })?.value
        guard state == expectedState,
              let code = items.first(where: { $0.name == "code" })?.value,
              !code.isEmpty else {
            throw SpotifyError.invalidCallback
        }
        return code
    }

    // MARK: - PKCE y utilidades

    private static func makeCodeVerifier() -> String {
        randomString(length: 64)
    }

    private static func randomString(length: Int) -> String {
        let characters = Array(
            "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~")
        var result = ""
        result.reserveCapacity(length)
        for _ in 0..<length {
            result.append(characters[Int.random(in: 0..<characters.count)])
        }
        return result
    }

    private static func codeChallenge(for verifier: String) -> String {
        let digest = SHA256.hash(data: Data(verifier.utf8))
        return Data(digest)
            .base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }

    private static func formEncoded(_ parameters: [String: String]) -> String {
        var allowed = CharacterSet.alphanumerics
        allowed.insert(charactersIn: "-._~")
        return parameters
            .sorted { $0.key < $1.key }
            .map { key, value in
                let encodedKey = key.addingPercentEncoding(
                    withAllowedCharacters: allowed) ?? key
                let encodedValue = value.addingPercentEncoding(
                    withAllowedCharacters: allowed) ?? value
                return "\(encodedKey)=\(encodedValue)"
            }
            .joined(separator: "&")
    }

    // MARK: - Modelos de la API de Spotify

    private struct PlaylistsPage: Decodable {
        let items: [PlaylistItem]
        let next: String?
    }

    private struct PlaylistItem: Decodable {
        let id: String
        let name: String
        let tracks: TracksInfo
        let images: [ImageInfo]?

        struct TracksInfo: Decodable {
            let total: Int
        }

        struct ImageInfo: Decodable {
            let url: String
        }
    }

    private struct TracksPage: Decodable {
        let items: [TrackItem]
        let next: String?
    }

    private struct TrackItem: Decodable {
        let track: TrackInfo?
    }

    private struct TrackInfo: Decodable {
        let name: String
        let artists: [ArtistInfo]

        struct ArtistInfo: Decodable {
            let name: String
        }
    }
}

/// Le dice a ASWebAuthenticationSession desde qué ventana presentarse.
private final class PresentationContextProvider: NSObject,
    ASWebAuthenticationPresentationContextProviding {

    func presentationAnchor(for session: ASWebAuthenticationSession)
        -> ASPresentationAnchor {
        let scenes = UIApplication.shared.connectedScenes
            .compactMap { $0 as? UIWindowScene }
        for scene in scenes {
            if let keyWindow = scene.windows.first(where: { $0.isKeyWindow }) {
                return keyWindow
            }
        }
        // Respaldo: cualquier ventana disponible.
        for scene in scenes {
            if let window = scene.windows.first {
                return window
            }
        }
        return ASPresentationAnchor()
    }
}
