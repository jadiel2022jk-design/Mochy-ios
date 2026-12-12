import SwiftUI

/// Pantalla «Ahora suena»: portada grande con fondo difuminado estilo Mochy,
/// progreso con seek, controles, aleatorio/repetir y acceso a las letras.
struct NowPlayingView: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var library: LibraryStore
    @Environment(\.dismiss) private var dismiss

    @State private var isScrubbing = false
    @State private var scrubTime: TimeInterval = 0
    @State private var showingLyrics = false

    var body: some View {
        ZStack {
            background

            if let song = player.currentSong {
                VStack(spacing: 24) {
                    topBar(song: song)

                    ArtworkImage(url: song.artworkURL, size: 300, cornerRadius: 28)
                        .shadow(color: .black.opacity(0.5), radius: 30, y: 12)
                        .scaleEffect(player.isPlaying ? 1.0 : 0.94)
                        .animation(.easeInOut(duration: 0.35), value: player.isPlaying)

                    VStack(spacing: 6) {
                        Text(song.trackName)
                            .font(.title2.weight(.bold))
                            .foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                        Text(song.artistName)
                            .font(.body)
                            .foregroundStyle(.white.opacity(0.7))
                            .lineLimit(1)
                        if let album = song.collectionName {
                            Text(album)
                                .font(.caption)
                                .foregroundStyle(.white.opacity(0.45))
                                .lineLimit(1)
                        }
                    }
                    .padding(.horizontal, 24)

                    progressBar

                    controls

                    bottomBar(song: song)

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 24)
                .padding(.top, 16)
            } else {
                Text("No hay ninguna canción sonando.")
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .sheet(isPresented: $showingLyrics) {
            if let song = player.currentSong {
                LyricsView(song: song)
                    .environmentObject(player)
            }
        }
    }

    // MARK: - Fondo con blur de la portada

    private var background: some View {
        ZStack {
            Color.black

            if let url = player.currentSong?.artworkURL {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.black
                }
                .blur(radius: 60)
                .opacity(0.55)
                .ignoresSafeArea()
            }
        }
        .ignoresSafeArea()
    }

    // MARK: - Barras y controles

    private func topBar(song: Song) -> some View {
        HStack {
            Button {
                dismiss()
            } label: {
                Image(systemName: "chevron.down")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.12), in: Circle())
            }
            .accessibilityLabel("Cerrar")

            Spacer()

            Text("Ahora suena")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white.opacity(0.85))

            Spacer()

            Button {
                library.toggleFavorite(song)
            } label: {
                Image(systemName: library.isFavorite(song) ? "heart.fill" : "heart")
                    .font(.title3)
                    .foregroundStyle(library.isFavorite(song) ? .pink : .white)
                    .frame(width: 44, height: 44)
                    .background(.white.opacity(0.12), in: Circle())
            }
            .accessibilityLabel(library.isFavorite(song) ? "Quitar de favoritos" : "Añadir a favoritos")
        }
    }

    private var progressBar: some View {
        VStack(spacing: 6) {
            Slider(
                value: Binding(
                    get: { isScrubbing ? scrubTime : player.currentTime },
                    set: { scrubTime = $0 }
                ),
                in: 0...max(player.duration, 1),
                onEditingChanged: { editing in
                    if editing {
                        isScrubbing = true
                        scrubTime = player.currentTime
                    } else {
                        player.seek(to: scrubTime)
                        isScrubbing = false
                    }
                }
            )
            .tint(.white)

            HStack {
                Text(formatTime(isScrubbing ? scrubTime : player.currentTime))
                Spacer()
                Text("-\(formatTime(max(player.duration - player.currentTime, 0)))")
            }
            .font(.caption.monospacedDigit())
            .foregroundStyle(.white.opacity(0.65))
        }
    }

    private var controls: some View {
        HStack(spacing: 36) {
            Button {
                player.previous()
            } label: {
                Image(systemName: "backward.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
            }
            .accessibilityLabel("Canción anterior")

            Button {
                player.togglePlayPause()
            } label: {
                Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                    .font(.system(size: 76))
                    .foregroundStyle(.white)
            }
            .accessibilityLabel(player.isPlaying ? "Pausar" : "Reproducir")

            Button {
                player.next()
            } label: {
                Image(systemName: "forward.fill")
                    .font(.system(size: 34))
                    .foregroundStyle(.white)
            }
            .accessibilityLabel("Siguiente canción")
        }
    }

    private func bottomBar(song: Song) -> some View {
        HStack {
            Button {
                player.toggleShuffle()
            } label: {
                Image(systemName: "shuffle")
                    .font(.title3)
                    .foregroundStyle(player.isShuffled ? Color.accentColor : .white.opacity(0.6))
                    .frame(width: 48, height: 48)
            }
            .accessibilityLabel(player.isShuffled ? "Desactivar aleatorio" : "Activar aleatorio")

            Spacer()

            Button {
                showingLyrics = true
            } label: {
                Label("Letra", systemImage: "text.quote")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 10)
                    .background(.white.opacity(0.14), in: Capsule())
            }

            Spacer()

            Button {
                player.cycleRepeatMode()
            } label: {
                Image(systemName: player.repeatMode == .one ? "repeat.1" : "repeat")
                    .font(.title3)
                    .foregroundStyle(player.repeatMode == .off ? .white.opacity(0.6) : Color.accentColor)
                    .frame(width: 48, height: 48)
            }
            .accessibilityLabel(repeatAccessibilityLabel)
        }
    }

    private var repeatAccessibilityLabel: String {
        switch player.repeatMode {
        case .off: return "Repetir desactivado"
        case .all: return "Repetir toda la cola"
        case .one: return "Repetir esta canción"
        }
    }

    private func formatTime(_ time: TimeInterval) -> String {
        let total = Int(time.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
