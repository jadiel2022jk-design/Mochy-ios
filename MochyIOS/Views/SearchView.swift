import SwiftUI

/// Buscar canciones con la iTunes Search API.
struct SearchView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore

    private let service = iTunesService()

    @State private var query = ""
    @State private var results: [Song] = []
    @State private var isSearching = false
    @State private var errorMessage: String?
    @State private var hasSearched = false

    var body: some View {
        NavigationView {
            Group {
                if isSearching {
                    ProgressView("Buscando…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if let errorMessage {
                    messageView(icon: "exclamationmark.triangle",
                                text: errorMessage)
                } else if !hasSearched {
                    messageView(icon: "magnifyingglass",
                                text: "Busca una canción, un artista o un álbum.")
                } else if results.isEmpty {
                    messageView(icon: "music.note",
                                text: "Sin resultados para «\(query)». Prueba con otro nombre.")
                } else {
                    List(results) { song in
                        SongRow(
                            song: song,
                            isCurrent: player.currentSong?.id == song.id,
                            isPlaying: player.isPlaying,
                            isFavorite: library.isFavorite(song)
                        ) {
                            library.toggleFavorite(song)
                        }
                        .listRowBackground(Color.black)
                        .onTapGesture {
                            player.play(song, in: results)
                        }
                    }
                    .listStyle(.plain)
                    .modifier(FondoListaTransparente())
                }
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Buscar")
            .searchable(text: $query, prompt: "Canción, artista o álbum")
            .onSubmit(of: .search) {
                Task { await search() }
            }
        }
    }

    private func messageView(icon: String, text: String) -> some View {
        VStack(spacing: 12) {
            Image(systemName: icon)
                .font(.largeTitle)
                .foregroundStyle(.white.opacity(0.5))
            Text(text)
                .multilineTextAlignment(.center)
                .foregroundStyle(.white.opacity(0.7))
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func search() async {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return }

        isSearching = true
        errorMessage = nil
        hasSearched = true

        do {
            results = try await service.search(term: term)
        } catch {
            results = []
            errorMessage = error.localizedDescription
        }

        isSearching = false
    }
}


/// `scrollContentBackground` exige iOS 16; en iOS 15 la lista
/// se queda con su fondo por defecto (las filas ya van en negro).
private struct FondoListaTransparente: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.scrollContentBackground(.hidden)
        } else {
            content
        }
    }
}
