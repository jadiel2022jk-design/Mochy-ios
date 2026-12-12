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
    /// pero acepta pedir otro tamaño cambiando la URL.
    var artworkURL: URL? {
        artworkURL(size: 600)
    }

    /// Portada con el tamaño elegido en Ajustes (calidad de portada).
    func artworkURL(size: Int) -> URL? {
        guard let artworkUrl100 else { return nil }
        let resized = artworkUrl100.replacingOccurrences(
            of: "100x100", with: "\(size)x\(size)")
        return URL(string: resized)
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
