import SwiftUI

/// Sound: reproductor de música para iPhone, adaptación de Mochy Music
/// (open source, GPL-3.0). Proyecto original:
/// https://github.com/realidkroo/Mochy-Music
@main
struct MochyIOSApp: App {
    @StateObject private var player = PlayerManager()
    @StateObject private var library = LibraryStore()
    @StateObject private var settings = AppSettings()
    @StateObject private var downloads = DownloadStore()
    @StateObject private var spotify = SpotifyService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .environmentObject(settings)
                .environmentObject(downloads)
                .environmentObject(spotify)
                .preferredColorScheme(settings.theme.colorScheme)
                .tint(settings.accentColor)
                .onAppear {
                    // Cada canción que suena entra en el historial.
                    player.onSongStarted = { [weak library] song in
                        library?.addToHistory(song)
                    }
                }
        }
    }
}
