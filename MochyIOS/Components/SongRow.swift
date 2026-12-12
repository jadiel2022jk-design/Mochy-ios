import SwiftUI

/// Fila de canción usada en Inicio, Buscar y Biblioteca.
struct SongRow: View {
    let song: Song
    let isCurrent: Bool
    let isPlaying: Bool
    let isFavorite: Bool
    var onToggleFavorite: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: song.artworkURL, size: 54, cornerRadius: 12)

            VStack(alignment: .leading, spacing: 3) {
                Text(song.trackName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isCurrent ? Color.accentColor : .white)
                    .lineLimit(1)

                Text(song.artistName)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.6))
                    .lineLimit(1)
            }

            Spacer()

            if isCurrent {
                Image(systemName: isPlaying ? "waveform" : "pause.fill")
                    .foregroundStyle(Color.accentColor)
            }

            Text(song.formattedDuration)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.white.opacity(0.45))

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(isFavorite ? .pink : .white.opacity(0.5))
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? "Quitar de favoritos" : "Añadir a favoritos")
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }
}
