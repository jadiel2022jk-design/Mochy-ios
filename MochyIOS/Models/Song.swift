import Foundation

/// Una canción tal como la devuelve la iTunes Search API.
/// También se usa para guardar favoritos e historial en local.
struct Song: Codable, Identifiable, Hashable {
    let trackId: Int
    let trackName: String
    let artistName: String
    let collectionName: String?
    let artworkUrl100: String?
    let previewUrl: String?
    let trackTimeMillis: Int?

    var id: Int { trackId }

    /// Portada en alta resolución: la API devuelve 100x100,
    /// pero acepta pedir 600x600 cambiando la URL.
    var artworkURL: URL? {
        guard let artworkUrl100 else { return nil }
        let hiRes = artworkUrl100.replacingOccurrences(of: "100x100", with: "600x600")
        return URL(string: hiRes)
    }

    /// URL de la vista previa de 30 segundos que reproduce AVPlayer.
    var previewURL: URL? {
        guard let previewUrl else { return nil }
        return URL(string: previewUrl)
    }

    /// Duración total de la canción en segundos (para buscar letras).
    var durationSeconds: Int {
        (trackTimeMillis ?? 0) / 1000
    }

    /// Duración formateada como m:ss.
    var formattedDuration: String {
        let total = durationSeconds
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
