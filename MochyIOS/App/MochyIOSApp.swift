import SwiftUI

/// Mochy iOS: versión para iPhone de Mochy Music (open source, GPL-3.0).
/// Proyecto original: https://github.com/realidkroo/Mochy-Music
@main
struct MochyIOSApp: App {
    @StateObject private var player = PlayerManager()
    @StateObject private var library = LibraryStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(player)
                .environmentObject(library)
                .preferredColorScheme(.dark)
                .tint(.pink)
                .onAppear {
                    // Cada canción que suena entra en el historial.
                    player.onSongStarted = { [weak library] song in
                        library?.addToHistory(song)
                    }
                }
        }
    }
}
