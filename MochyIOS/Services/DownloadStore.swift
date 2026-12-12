import Foundation

/// Una canción descargada: sus metadatos y el archivo local.
/// Ojo: lo que se descarga es la vista previa de 30 segundos,
/// que es el audio que da la fuente actual (iTunes Search API).
struct DownloadedSong: Codable, Identifiable, Hashable {
    let song: Song
    let fileName: String
    let downloadedAt: Date

    var id: Int { song.id }
}

/// Descargas offline: guarda el audio en Documents/Descargas
/// y los metadatos en UserDefaults. El reproductor usa el archivo
/// local automáticamente cuando la canción está descargada.
@MainActor
final class DownloadStore: ObservableObject {

    @Published private(set) var downloads: [DownloadedSong] = []
    /// IDs de canciones que se están descargando ahora mismo.
    @Published private(set) var downloadingIDs: Set<Int> = []
    /// Último error de descarga, para mostrarlo en la interfaz.
    @Published var errorMessage: String?

    private let storageKey = "sound.descargas"

    init() {
        downloads = Self.load(key: storageKey)
        // Si el usuario borró archivos a mano, limpiar registros huérfanos.
        downloads.removeAll { Self.localFileURL(fileName: $0.fileName) == nil }
    }

    // MARK: - Consultas

    func isDownloaded(_ song: Song) -> Bool {
        downloads.contains { $0.id == song.id }
    }

    func isDownloading(_ song: Song) -> Bool {
        downloadingIDs.contains(song.id)
    }

    /// Canciones descargadas, listas para reproducir como cola.
    var downloadedSongs: [Song] {
        downloads.map(\.song)
    }

    /// Espacio total que ocupan las descargas, formateado (ej. «12,4 MB»).
    var formattedTotalSize: String {
        var total: Int64 = 0
        for download in downloads {
            if let url = Self.localFileURL(fileName: download.fileName),
               let size = try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize {
                total += Int64(size)
            }
        }
        return ByteCountFormatter.string(fromByteCount: total, countStyle: .file)
    }

    // MARK: - Descargar y eliminar

    func download(_ song: Song) async {
        guard !isDownloaded(song), !isDownloading(song) else { return }
        guard let previewURL = song.previewURL else {
            errorMessage = "Esta canción no tiene audio para descargar."
            return
        }

        downloadingIDs.insert(song.id)
        errorMessage = nil
        defer { downloadingIDs.remove(song.id) }

        do {
            let (temporaryURL, response) = try await URLSession.shared.download(from: previewURL)
            guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
                errorMessage = "No se pudo descargar «\(song.trackName)». Inténtalo de nuevo."
                return
            }

            let fileName = "\(song.id).m4a"
            let destination = try Self.downloadsDirectory()
                .appendingPathComponent(fileName)
            if FileManager.default.fileExists(atPath: destination.path) {
                try FileManager.default.removeItem(at: destination)
            }
            try FileManager.default.moveItem(at: temporaryURL, to: destination)

            downloads.insert(
                DownloadedSong(song: song, fileName: fileName, downloadedAt: Date()),
                at: 0
            )
            save()
        } catch {
            errorMessage = "No se pudo descargar «\(song.trackName)». Revisa tu conexión."
        }
    }

    func delete(_ song: Song) {
        guard let download = downloads.first(where: { $0.id == song.id }) else { return }
        if let url = Self.localFileURL(fileName: download.fileName) {
            try? FileManager.default.removeItem(at: url)
        }
        downloads.removeAll { $0.id == song.id }
        save()
    }

    func deleteAll() {
        for download in downloads {
            if let url = Self.localFileURL(fileName: download.fileName) {
                try? FileManager.default.removeItem(at: url)
            }
        }
        downloads = []
        save()
    }

    // MARK: - Archivos locales (lo usa también el reproductor)

    /// Carpeta Documents/Descargas, creada si no existe.
    nonisolated static func downloadsDirectory() throws -> URL {
        let documents = try FileManager.default.url(
            for: .documentDirectory,
            in: .userDomainMask,
            appropriateFor: nil,
            create: true
        )
        let folder = documents.appendingPathComponent("Descargas", isDirectory: true)
        try FileManager.default.createDirectory(
            at: folder, withIntermediateDirectories: true)
        return folder
    }

    /// URL del archivo descargado de una canción, si existe en disco.
    /// El reproductor la consulta para tocar offline sin acoplarse a este store.
    nonisolated static func localFileURL(trackId: Int) -> URL? {
        localFileURL(fileName: "\(trackId).m4a")
    }

    nonisolated static func localFileURL(fileName: String) -> URL? {
        guard let folder = try? downloadsDirectory() else { return nil }
        let url = folder.appendingPathComponent(fileName)
        return FileManager.default.fileExists(atPath: url.path) ? url : nil
    }

    // MARK: - Persistencia de metadatos

    private func save() {
        if let data = try? JSONEncoder().encode(downloads) {
            UserDefaults.standard.set(data, forKey: storageKey)
        }
    }

    private static func load(key: String) -> [DownloadedSong] {
        guard let data = UserDefaults.standard.data(forKey: key),
              let items = try? JSONDecoder().decode([DownloadedSong].self, from: data) else {
            return []
        }
        return items
    }
}
