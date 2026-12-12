import SwiftUI

/// Fila de canción usada en Inicio, Buscar y Biblioteca.
/// Incluye favorito y botón de descarga offline.
struct SongRow: View {
    let song: Song
    let isCurrent: Bool
    let isPlaying: Bool
    let isFavorite: Bool
    var onToggleFavorite: () -> Void

    @EnvironmentObject private var settings: AppSettings
    @EnvironmentObject private var downloads: DownloadStore

    var body: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: song.artworkURL(size: settings.artworkPixels),
                         size: 54, cornerRadius: 12)

            VStack(alignment: .leading, spacing: 3) {
                Text(song.trackName)
                    .font(.body.weight(.semibold))
                    .foregroundStyle(isCurrent ? settings.accentColor : .primary)
                    .lineLimit(1)

                Text(song.artistName)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if isCurrent {
                Image(systemName: isPlaying ? "waveform" : "pause.fill")
                    .foregroundStyle(settings.accentColor)
            }

            Text(song.formattedDuration)
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary.opacity(0.7))

            downloadButton

            Button(action: onToggleFavorite) {
                Image(systemName: isFavorite ? "heart.fill" : "heart")
                    .foregroundStyle(isFavorite ? settings.accentColor : .secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel(isFavorite ? "Quitar de favoritos" : "Añadir a favoritos")
        }
        .padding(.vertical, 4)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var downloadButton: some View {
        if downloads.isDownloading(song) {
            ProgressView()
                .frame(width: 24, height: 24)
                .accessibilityLabel("Descargando")
        } else if downloads.isDownloaded(song) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(settings.accentColor)
                .accessibilityLabel("Descargada, disponible sin conexión")
        } else {
            Button {
                Task { await downloads.download(song) }
            } label: {
                Image(systemName: "arrow.down.circle")
                    .foregroundStyle(.secondary)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Descargar para escuchar sin conexión")
        }
    }
}
