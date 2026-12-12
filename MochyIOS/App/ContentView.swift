import SwiftUI

/// Vista raíz: pestañas Inicio / Buscar / Biblioteca / Ajustes,
/// con el mini-reproductor flotando encima.
struct ContentView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore
    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var downloads: DownloadStore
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

            SettingsView()
                .tabItem {
                    Label("Ajustes", systemImage: "gearshape.fill")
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
                .environmentObject(library)
                .environmentObject(settings)
                .environmentObject(downloads)
        }
        .alert("Descargas", isPresented: downloadErrorBinding) {
            Button("Entendido", role: .cancel) {
                downloads.errorMessage = nil
            }
        } message: {
            Text(downloads.errorMessage ?? "")
        }
    }

    private var downloadErrorBinding: Binding<Bool> {
        Binding(
            get: { downloads.errorMessage != nil },
            set: { if !$0 { downloads.errorMessage = nil } }
        )
    }
}
