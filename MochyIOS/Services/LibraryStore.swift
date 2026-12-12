import Foundation

/// Biblioteca local: favoritos («Me gusta») e historial de reproducidas.
/// Se guarda en UserDefaults como JSON, sin cuentas ni servidores.
@MainActor
final class LibraryStore: ObservableObject {

    @Published private(set) var favorites: [Song] = []
    @Published private(set) var history: [Song] = []

    private let favoritesKey = "mochy.favoritos"
    private let historyKey = "mochy.historial"
    private let historyLimit = 50

    init() {
        favorites = Self.load(key: favoritesKey)
        history = Self.load(key: historyKey)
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
