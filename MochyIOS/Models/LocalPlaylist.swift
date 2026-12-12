import Foundation

/// Playlist guardada en el iPhone (por ejemplo, importada de Spotify).
/// Las canciones ya vienen emparejadas con la iTunes Search API,
/// así que se reproducen como cualquier otra canción de la app.
struct LocalPlaylist: Codable, Identifiable, Hashable {
    let id: UUID
    /// ID de la playlist en Spotify, si viene de ahí (para no duplicarla
    /// al volver a sincronizar: se reemplaza la anterior).
    let spotifyID: String?
    var name: String
    /// Origen visible: «Spotify» o «Local».
    var source: String
    var songs: [Song]
    var createdAt: Date

    init(id: UUID = UUID(),
         spotifyID: String? = nil,
         name: String,
         source: String,
         songs: [Song],
         createdAt: Date = Date()) {
        self.id = id
        self.spotifyID = spotifyID
        self.name = name
        self.source = source
        self.songs = songs
        self.createdAt = createdAt
    }
}
