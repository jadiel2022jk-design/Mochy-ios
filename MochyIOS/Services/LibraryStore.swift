import Foundation

/// Biblioteca local: favoritos («Me gusta»), historial de reproducidas
/// y playlists guardadas (por ejemplo, importadas de Spotify).
/// Se guarda en UserDefaults como JSON, sin cuentas ni servidores.
@MainActor
final class LibraryStore: ObservableObject {

    @Published private(set) var favorites: [Song] = []
    @Published private(set) var history: [Song] = []
    @Published private(set) var playlists: [LocalPlaylist] = []

    private let favoritesKey = "mochy.favoritos"
    private let historyKey = "mochy.historial"
    private let playlistsKey = "sound.playlists"
    private let historyLimit = 50

    init() {
        favorites = Self.load(key: favoritesKey)
        history = Self.load(key: historyKey)
        playlists = Self.loadPlaylists(key: playlistsKey)
    }

    // MARK: - Favoritos

    func isFavorite(_ song: Song) -> Bool {
        favorites.contains { $0.id == song.id }
    }

    func toggleFavorite(_ song: Song) {
        if isFavorite(song) {
            favorites.removeAll { $0.id == song.id }
        } else {
            favorites.insert(song, at: 0)
        }
        Self.save(favorites, key: favoritesKey)
    }

    // MARK: - Historial

    func addToHistory(_ song: Song) {
        history.removeAll { $0.id == song.id }
        history.insert(song, at: 0)
        if history.count > historyLimit {
            history = Array(history.prefix(historyLimit))
        }
        Self.save(history, key: historyKey)
    }

    func clearHistory() {
        history = []
        Self.save(history, key: historyKey)
    }

    // MARK: - Playlists locales (Spotify y demás)

    /// Guarda una playlist; si ya existía una del mismo origen
    /// (mismo ID de Spotify), la reemplaza en vez de duplicarla.
    func addOrReplacePlaylist(_ playlist: LocalPlaylist) {
        if let spotifyID = playlist.spotifyID,
           let index = playlists.firstIndex(where: { $0.spotifyID == spotifyID }) {
            playlists[index] = playlist
        } else {
            playlists.insert(playlist, at: 0)
        }
        savePlaylists()
    }

    func deletePlaylist(_ playlist: LocalPlaylist) {
        playlists.removeAll { $0.id == playlist.id }
        savePlaylists()
    }

    /// ¿Ya está importada esta playlist de Spotify?
    func hasSpotifyPlaylist(id: String) -> Bool {
        playlists.contains { $0.spotifyID == id }
    }

    private func savePlaylists() {
        if let data = try? JSONEncoder().encode(playlists) {
            UserDefaults.standard.set(data, forKey: playlistsKey)
        }
    }

    private static func loadPlaylists(key: String) -> [LocalPlaylist] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let items = try? JSONDecoder().decode([LocalPlaylist].self, from: data) else {
            return []
        }
        return items
    }

    // MARK: - Persistencia

    private static func load(key: String) -> [Song] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let songs = try? JSONDecoder().decode([Song].self, from: data) else {
            return []
        }
        return songs
    }

    private static func save(_ songs: [Song], key: String) {
        if let data = try? JSONEncoder().encode(songs) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
