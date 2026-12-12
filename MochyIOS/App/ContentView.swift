import SwiftUI

/// Vista raíz: pestañas Inicio / Buscar / Biblioteca,
/// con el mini-reproductor flotando encima.
struct ContentView: View {
    @EnvironmentObject private var player: PlayerManager
    @State private var showingNowPlaying = false

    var body: some View {
        TabView {
            HomeView()
                .tabItem {
                    Label("Inicio", systemImage: "house.fill")
                }

            SearchView()
                .tabItem {
                    Label("Buscar", systemImage: "magnifyingglass")
                }

            LibraryView()
                .tabItem {
                    Label("Biblioteca", systemImage: "music.note.list")
                }
        }
        .safeAreaInset(edge: .bottom) {
            MiniPlayer {
                showingNowPlaying = true
            }
            .padding(.bottom, 4)
        }
        .sheet(isPresented: $showingNowPlaying) {
            NowPlayingView()
                .environmentObject(player)
        }
    }
}
