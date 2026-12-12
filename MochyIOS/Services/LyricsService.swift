import Foundation

/// Una línea de letra con su marca de tiempo (para letras sincronizadas).
struct LyricLine: Identifiable, Equatable {
    let id = UUID()
    let time: TimeInterval
    let text: String
}

/// Letras sincronizadas desde LRCLIB (https://lrclib.net), API pública sin clave.
struct LyricsService {

    private struct LyricsResponse: Decodable {
        let syncedLyrics: String?
        let plainLyrics: String?
    }

    /// Devuelve las líneas sincronizadas, o nil si LRCLIB no tiene la canción.
    func fetchLyrics(for song: Song) async -> [LyricLine]? {
        var components = URLComponents(string: "https://lrclib.net/api/get")
        components?.queryItems = [
            URLQueryItem(name: "artist_name", value: song.artistName),
            URLQueryItem(name: "track_name", value: song.trackName),
            URLQueryItem(name: "album_name", value: song.collectionName ?? ""),
            URLQueryItem(name: "duration", value: String(song.durationSeconds))
        ]

        guard let url = components?.url else { return nil }

        var request = URLRequest(url: url)
        request.setValue("Mochy iOS (proyecto open source)", forHTTPHeaderField: "User-Agent")

        guard let (data, response) = try? await URLSession.shared.data(for: request),
              let http = response as? HTTPURLResponse,
              http.statusCode == 200,
              let decoded = try? JSONDecoder().decode(LyricsResponse.self, from: data) else {
            return nil
        }

        if let synced = decoded.syncedLyrics, !synced.isEmpty {
            let lines = Self.parseLRC(synced)
            return lines.isEmpty ? nil : lines
        }

        // Sin sincronía: se muestra la letra plana, toda desde el segundo 0.
        if let plain = decoded.plainLyrics, !plain.isEmpty {
            return plain
                .split(separator: "\n", omittingEmptySubsequences: false)
                .map { LyricLine(time: 0, text: String($0)) }
        }

        return nil
    }

    /// Parsea el formato LRC: líneas tipo [01:23.45] texto de la línea
    static func parseLRC(_ lrc: String) -> [LyricLine] {
        var result: [LyricLine] = []
        let pattern = #"\[(\d+):(\d+)(?:[.:](\d+))?\]\s?(.*)"#
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return [] }

        for rawLine in lrc.split(separator: "\n") {
            let line = String(rawLine)
            let range = NSRange(line.startIndex..., in: line)
            guard let match = regex.firstMatch(in: line, range: range),
                  match.numberOfRanges == 5,
                  let minutesRange = Range(match.range(at: 1), in: line),
                  let secondsRange = Range(match.range(at: 2), in: line),
                  let textRange = Range(match.range(at: 4), in: line),
                  let minutes = Double(line[minutesRange]),
                  let seconds = Double(line[secondsRange]) else {
                continue
            }

            var fraction = 0.0
            if let fractionRange = Range(match.range(at: 3), in: line),
               let fractionValue = Double(line[fractionRange]) {
                // .45 son centésimas; .450 serían milésimas.
                let digits = line[fractionRange].count
                fraction = fractionValue / pow(10.0, Double(digits))
            }

            let text = String(line[textRange]).trimmingCharacters(in: .whitespaces)
            result.append(LyricLine(time: minutes * 60 + seconds + fraction,
                                    text: text.isEmpty ? "♪" : text))
        }

        return result.sorted { $0.time < $1.time }
    }
}
