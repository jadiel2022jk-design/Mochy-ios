import SwiftUI

/// Letra sincronizada de la canción actual (desde LRCLIB),
/// con la línea actual resaltada y desplazamiento automático.
struct LyricsView: View {
    let song: Song

    @EnvironmentObject private var player: PlayerManager
    @Environment(\.dismiss) private var dismiss

    private let service = LyricsService()

    @State private var lines: [LyricLine]?
    @State private var isLoading = true

    var body: some View {
        ZStack {
            background

            VStack(spacing: 0) {
                header

                if isLoading {
                    Spacer()
                    ProgressView("Buscando la letra…")
                        .tint(.white)
                        .foregroundStyle(.white)
                    Spacer()
                } else if let lines, !lines.isEmpty {
                    lyricsList(lines)
                } else {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "text.quote")
                            .font(.largeTitle)
                            .foregroundStyle(.white.opacity(0.5))
                        Text("No encontramos la letra de esta canción todavía.")
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.white.opacity(0.75))
                            .padding(.horizontal, 40)
                    }
                    Spacer()
                }
            }
        }
        .task {
            lines = await service.fetchLyrics(for: song)
            isLoading = false
        }
    }

    private var background: some View {
        ZStack {
            Color.black

            if let url = song.artworkURL {
                AsyncImage(url: url) { image in
                    image
                        .resizable()
                        .scaledToFill()
                } placeholder: {
                    Color.black
                }
                .blur(radius: 60)
                .opacity(0.5)
                .ignoresSafeArea()
            }
        }
        .ignoresSafeArea()
    }

    private var header: some View {
        HStack(spacing: 12) {
            ArtworkImage(url: song.artworkURL, size: 48, cornerRadius: 10)

            VStack(alignment: .leading, spacing: 2) {
                Text(song.trackName)
                    .font(.headline)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                Text(song.artistName)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.65))
                    .lineLimit(1)
            }

            Spacer()

            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(width: 38, height: 38)
                    .background(.white.opacity(0.12), in: Circle())
            }
            .accessibilityLabel("Cerrar letra")
        }
        .padding(16)
    }

    private func lyricsList(_ lines: [LyricLine]) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 18) {
                    ForEach(lines) { line in
                        Text(line.text)
                            .font(.title3.weight(.bold))
                            .foregroundStyle(
                                isCurrent(line, in: lines)
                                    ? .white
                                    : .white.opacity(0.4)
                            )
                            .scaleEffect(isCurrent(line, in: lines) ? 1.04 : 1.0,
                                         anchor: .leading)
                            .animation(.easeInOut(duration: 0.25),
                                       value: currentLineID(in: lines))
                            .id(line.id)
                            .onTapGesture {
                                // Tocar una línea salta a ese momento
                                // (dentro de la vista previa de 30 s).
                                if line.time <= player.duration {
                                    player.seek(to: line.time)
                                }
                            }
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 24)
            }
            .onChange(of: currentLineID(in: lines)) { newID in
                guard let newID else { return }
                withAnimation(.easeInOut(duration: 0.4)) {
                    proxy.scrollTo(newID, anchor: .center)
                }
            }
        }
    }

    /// ID de la línea que suena ahora según el tiempo del reproductor.
    private func currentLineID(in lines: [LyricLine]) -> UUID? {
        lines.last { $0.time <= player.currentTime }?.id
    }

    private func isCurrent(_ line: LyricLine, in lines: [LyricLine]) -> Bool {
        line.id == currentLineID(in: lines)
    }
}
