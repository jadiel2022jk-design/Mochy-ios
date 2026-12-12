import SwiftUI

/// Inicio: tendencias y sugerencias usando búsquedas fijas
/// contra la misma iTunes Search API.
struct HomeView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore

    private let service = iTunesService()

    /// Secciones de la pantalla de inicio: título + término de búsqueda.
    private let sections: [(title: String, term: String)] = [
        ("Tendencias", "top hits 2026"),
        ("Reguetón y urbano", "reggaeton hits"),
        ("Pop latino", "pop latino"),
        ("Rock clásico", "classic rock"),
        ("Para relajarte", "acoustic chill")
    ]

    @State private var songsBySection: [String: [Song]] = [:]
    @State private var isLoading = true
    @State private var errorMessage: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    header

                    if isLoading {
                        ProgressView("Cargando música…")
                            .frame(maxWidth: .infinity)
                            .padding(.top, 40)
                    } else if let errorMessage {
                        VStack(spacing: 12) {
                            Image(systemName: "wifi.slash")
                                .font(.largeTitle)
                                .foregroundStyle(.white.opacity(0.5))
                            Text(errorMessage)
                                .multilineTextAlignment(.center)
                                .foregroundStyle(.white.opacity(0.7))
                            Button("Reintentar") {
                                Task { await load() }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    } else {
                        ForEach(sections, id: \.title) { section in
                            if let songs = songsBySection[section.title], !songs.isEmpty {
                                sectionView(title: section.title, songs: songs)
                            }
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 24)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationBarHidden(true)
            .task {
                await load()
            }
            .refreshable {
                await load()
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("Mochy")
                .font(.system(size: 40, weight: .bold, design: .rounded))
                .foregroundStyle(
                    LinearGradient(colors: [.pink, .purple],
                                   startPoint: .leading,
                                   endPoint: .trailing)
                )
            Text("Tu música, sin cuentas y sin anuncios")
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.6))
        }
        .padding(.top, 16)
    }

    private func sectionView(title: String, songs: [Song]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(title)
                .font(.title3.weight(.bold))
                .foregroundStyle(.white)

            ForEach(songs.prefix(6)) { song in
                SongRow(
                    song: song,
                    isCurrent: player.currentSong?.id == song.id,
                    isPlaying: player.isPlaying,
                    isFavorite: library.isFavorite(song)
                ) {
                    library.toggleFavorite(song)
                }
                .onTapGesture {
                    player.play(song, in: songs)
                }
            }
        }
    }

    private func load() async {
        isLoading = songsBySection.isEmpty
        errorMessage = nil

        var loaded: [String: [Song]] = [:]
        var lastError: Error?

        for section in sections {
            do {
                loaded[section.title] = try await service.search(term: section.term, limit: 12)
            } catch {
                lastError = error
            }
        }

        songsBySection = loaded
        isLoading = false

        if loaded.values.allSatisfy({ $0.isEmpty }) {
            errorMessage = lastError?.localizedDescription
                ?? "No se pudo cargar la música. Revisa tu conexión."
        }
    }
}
