import SwiftUI

/// Mini-reproductor persistente que flota sobre la barra de pestañas.
/// Al tocarlo se abre la pantalla «Ahora suena».
struct MiniPlayer: View {
    @EnvironmentObject private var player: PlayerManager
    @EnvironmentObject private var settings: AppSettings
    var onTap: () -> Void

    var body: some View {
        if let song = player.currentSong {
            HStack(spacing: 12) {
                ArtworkImage(url: song.artworkURL(size: settings.artworkPixels), size: 46, cornerRadius: 10)

                VStack(alignment: .leading, spacing: 2) {
                    Text(song.trackName)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(1)
                    Text(song.artistName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.fill" : "play.fill")
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                }
                .accessibilityLabel(player.isPlaying ? "Pausar" : "Reproducir")

                Button {
                    player.next()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.title3)
                        .foregroundStyle(.primary)
                        .frame(width: 40, height: 40)
                }
                .accessibilityLabel("Siguiente canción")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(Color.primary.opacity(0.12), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.35), radius: 16, y: 6)
            .padding(.horizontal, 12)
            .onTapGesture(perform: onTap)
        }
    }
}
