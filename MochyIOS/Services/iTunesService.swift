import Foundation

/// Búsqueda de canciones con la iTunes Search API pública de Apple.
/// No necesita clave de API.
struct iTunesService {

    private struct SearchResponse: Decodable {
        let results: [Song]
    }

    enum ServiceError: LocalizedError {
        case invalidURL
        case badResponse

        var errorDescription: String? {
            switch self {
            case .invalidURL:
                return "La búsqueda no es válida."
            case .badResponse:
                return "El servidor no respondió bien. Inténtalo de nuevo."
            }
        }
    }

    /// Busca canciones por texto libre (artista, título, álbum...).
    func search(term: String, limit: Int = 50) async throws -> [Song] {
        var components = URLComponents(string: "https://itunes.apple.com/search")
        components?.queryItems = [
            URLQueryItem(name: "term", value: term),
            URLQueryItem(name: "media", value: "music"),
            URLQueryItem(name: "entity", value: "song"),
            URLQueryItem(name: "limit", value: String(limit))
        ]

        guard let url = components?.url else {
            throw ServiceError.invalidURL
        }

        let (data, response) = try await URLSession.shared.data(from: url)

        guard let http = response as? HTTPURLResponse, http.statusCode == 200 else {
            throw ServiceError.badResponse
        }

        let decoded = try JSONDecoder().decode(SearchResponse.self, from: data)
        // Solo canciones que se pueden reproducir (con vista previa).
        return decoded.results.filter { $0.previewUrl != nil }
    }
}
