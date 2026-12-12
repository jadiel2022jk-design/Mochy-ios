import Foundation
import AVFoundation
import MediaPlayer
import UIKit

/// Modo de repetición de la cola.
enum RepeatMode: String, CaseIterable {
    case off
    case all
    case one
}

/// Reproductor de la app.
///
/// Está desacoplado de la fuente de audio: hoy reproduce la vista previa
/// de 30 segundos que da la iTunes Search API (`Song.previewURL`), pero
/// toda la lógica (cola, aleatorio, repetir, pantalla de bloqueo) trabaja
/// sobre `Song`, así que cambiar la fuente en el futuro (MusicKit, un
/// servidor propio...) solo exige cambiar `load(_:)`. Las canciones
/// descargadas ya suenan desde su archivo local en Documents/Descargas.
@MainActor
final class PlayerManager: ObservableObject {

    // MARK: - Estado publicado

    @Published private(set) var currentSong: Song?
    @Published private(set) var queue: [Song] = []
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: TimeInterval = 0
    @Published private(set) var duration: TimeInterval = 0
    @Published var isShuffled = false
    @Published var repeatMode: RepeatMode = .off

    /// Se llama cada vez que empieza una canción (para el historial).
    var onSongStarted: ((Song) -> Void)?

    // MARK: - Privado

    private let player = AVPlayer()
    private var currentIndex = 0
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?
    private var artworkCache: [Int: UIImage] = [:]

    init() {
        configureAudioSession()
        configureRemoteCommands()
        observePlaybackTime()
    }

    // MARK: - Reproducción

    /// Reproduce una canción dentro de una cola (la lista desde la que se tocó).
    func play(_ song: Song, in queue: [Song]) {
        self.queue = queue.isEmpty ? [song] : queue
        currentIndex = self.queue.firstIndex(of: song) ?? 0
        load(song)
    }

    func togglePlayPause() {
        guard currentSong != nil else { return }
        if isPlaying {
            player.pause()
            isPlaying = false
        } else {
            player.play()
            isPlaying = true
        }
        updateNowPlayingInfo()
    }

    func next() {
        guard !queue.isEmpty else { return }

        if isShuffled, queue.count > 1 {
            var newIndex = currentIndex
            while newIndex == currentIndex {
                newIndex = Int.random(in: 0..<queue.count)
            }
            currentIndex = newIndex
        } else if currentIndex + 1 < queue.count {
            currentIndex += 1
        } else if repeatMode == .all {
            currentIndex = 0
        } else {
            // Fin de la cola: parar y volver al principio.
            player.pause()
            player.seek(to: .zero)
            isPlaying = false
            currentTime = 0
            updateNowPlayingInfo()
            return
        }

        load(queue[currentIndex])
    }

    func previous() {
        guard !queue.isEmpty else { return }

        // Si ya llevas más de 3 segundos, «anterior» reinicia la canción.
        if currentTime > 3 {
            seek(to: 0)
            return
        }

        currentIndex = currentIndex > 0 ? currentIndex - 1 : queue.count - 1
        load(queue[currentIndex])
    }

    func seek(to time: TimeInterval) {
        let target = CMTime(seconds: max(0, time), preferredTimescale: 600)
        player.seek(to: target)
        currentTime = max(0, time)
        updateNowPlayingInfo()
    }

    func toggleShuffle() {
        isShuffled.toggle()
    }

    func cycleRepeatMode() {
        switch repeatMode {
        case .off: repeatMode = .all
        case .all: repeatMode = .one
        case .one: repeatMode = .off
        }
    }

    // MARK: - Carga de la fuente de audio

    private func load(_ song: Song) {
        // Si la canción está descargada, suena desde el archivo local
        // (offline); si no, desde la vista previa en línea.
        guard let url = DownloadStore.localFileURL(trackId: song.id)
            ?? song.previewURL else { return }

        currentSong = song
        currentTime = 0
        duration = 0

        try? AVAudioSession.sharedInstance().setActive(true)

        let item = AVPlayerItem(url: url)
        player.replaceCurrentItem(with: item)
        player.play()
        isPlaying = true

        observeEnd(of: item)
        onSongStarted?(song)
        updateNowPlayingInfo()
        loadArtwork(for: song)
    }

    private func handlePlaybackEnded() {
        if repeatMode == .one, let song = currentSong {
            load(song)
        } else {
            next()
        }
    }

    // MARK: - Observadores

    private func observePlaybackTime() {
        let interval = CMTime(seconds: 0.25, preferredTimescale: 600)
        timeObserver = player.addPeriodicTimeObserver(forInterval: interval, queue: .main) { [weak self] time in
            Task { @MainActor in
                guard let self else { return }
                self.currentTime = time.seconds.isFinite ? time.seconds : 0
                if let itemDuration = self.player.currentItem?.duration.seconds,
                   itemDuration.isFinite, itemDuration > 0 {
                    self.duration = itemDuration
                }
            }
        }
    }

    private func observeEnd(of item: AVPlayerItem) {
        if let endObserver {
            NotificationCenter.default.removeObserver(endObserver)
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: item,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.handlePlaybackEnded()
            }
        }
    }

    // MARK: - Sesión de audio y pantalla de bloqueo

    private func configureAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .default)
            // La sesión se activa al reproducir la primera canción,
            // no al abrir la app (así el arranque no toca el audio).
        } catch {
            // Sin sesión activa la app sigue funcionando en primer plano.
            print("No se pudo activar la sesión de audio: \(error)")
        }
    }

    private func configureRemoteCommands() {
        let center = MPRemoteCommandCenter.shared()

        center.playCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, !self.isPlaying else { return }
                self.togglePlayPause()
            }
            return .success
        }

        center.pauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                guard let self, self.isPlaying else { return }
                self.togglePlayPause()
            }
            return .success
        }

        center.togglePlayPauseCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.togglePlayPause()
            }
            return .success
        }

        center.nextTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.next()
            }
            return .success
        }

        center.previousTrackCommand.addTarget { [weak self] _ in
            Task { @MainActor in
                self?.previous()
            }
            return .success
        }

        center.changePlaybackPositionCommand.addTarget { [weak self] event in
            guard let event = event as? MPChangePlaybackPositionCommandEvent else {
                return .commandFailed
            }
            Task { @MainActor in
                self?.seek(to: event.positionTime)
            }
            return .success
        }
    }

    private func updateNowPlayingInfo() {
        guard let song = currentSong else {
            MPNowPlayingInfoCenter.default().nowPlayingInfo = nil
            return
        }

        var info: [String: Any] = [
            MPMediaItemPropertyTitle: song.trackName,
            MPMediaItemPropertyArtist: song.artistName,
            MPMediaItemPropertyAlbumTitle: song.collectionName ?? "",
            MPNowPlayingInfoPropertyElapsedPlaybackTime: currentTime,
            MPNowPlayingInfoPropertyPlaybackRate: isPlaying ? 1.0 : 0.0
        ]

        if duration > 0 {
            info[MPMediaItemPropertyPlaybackDuration] = duration
        }

        if let image = artworkCache[song.id] {
            info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(boundsSize: image.size) { _ in
                image
            }
        }

        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func loadArtwork(for song: Song) {
        guard artworkCache[song.id] == nil, let url = song.artworkURL else { return }

        Task { [weak self] in
            guard let (data, _) = try? await URLSession.shared.data(from: url),
                  let image = UIImage(data: data) else {
                return
            }
            await MainActor.run {
                self?.artworkCache[song.id] = image
                if self?.currentSong?.id == song.id {
                    self?.updateNowPlayingInfo()
                }
            }
        }
    }
}
