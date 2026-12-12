import SwiftUI

/// Biblioteca: favoritos («Me gusta») e historial, guardados en el iPhone.
struct LibraryView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    favoritesSection
                    historySection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 16)
            }
            .background(Color.black.ignoresSafeArea())
            .navigationTitle("Biblioteca")
        }
    }

    // MARK: - Favoritos

    private var favoritesSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Me gusta", systemImage: "heart.fill")
                .font(.title3.weight(.bold))
                .foregroundStyle(.pink)

            if library.favorites.isEmpty {
                emptyText("Todavía no tienes favoritos. Toca el corazón en cualquier canción para guardarla aquí.")
            } else {
                ForEach(library.favorites) { song in
                    SongRow(
                        song: song,
                        isCurrent: player.currentSong?.id == song.id,
                        isPlaying: player.isPlaying,
                        isFavorite: true
                    ) {
                        library.toggleFavorite(song)
                    }
                    .onTapGesture {
                        player.play(song, in: library.favorites)
                    }
                }
            }
        }
    }

    // MARK: - Historial

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label("Escuchadas recientemente", systemImage: "clock.arrow.circlepath")
                    .font(.title3.weight(.bold))
                    .foregroundStyle(.white)

                Spacer()

                if !library.history.isEmpty {
                    Button("Borrar") {
                        library.clearHistory()
                    }
                    .font(.subheadline)
                }
            }

            if library.history.isEmpty {
                emptyText("Aquí aparecerán las canciones que vayas escuchando.")
            } else {
                ForEach(library.history) { song in
                    SongRow(
                        song: song,
                        isCurrent: player.currentSong?.id == song.id,
                        isPlaying: player.isPlaying,
                        isFavorite: library.isFavorite(song)
                    ) {
                        library.toggleFavorite(song)
                    }
                    .onTapGesture {
                        player.play(song, in: library.history)
                    }
                }
            }
        }
    }

    private func emptyText(_ text: String) -> some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.55))
            .padding(.vertical, 8)
    }
}
