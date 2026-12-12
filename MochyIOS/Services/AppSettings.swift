import SwiftUI

/// Colores de acento que se pueden elegir en Ajustes.
enum AccentOption: String, CaseIterable, Identifiable {
    case rosa
    case morado
    case azul
    case turquesa
    case verde
    case naranja
    case rojo

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .rosa: return "Rosa"
        case .morado: return "Morado"
        case .azul: return "Azul"
        case .turquesa: return "Turquesa"
        case .verde: return "Verde"
        case .naranja: return "Naranja"
        case .rojo: return "Rojo"
        }
    }

    var color: Color {
        switch self {
        case .rosa: return .pink
        case .morado: return .purple
        case .azul: return .blue
        case .turquesa: return .teal
        case .verde: return .green
        case .naranja: return .orange
        case .rojo: return .red
        }
    }
}

/// Tema de la app.
enum ThemeOption: String, CaseIterable, Identifiable {
    case automatico
    case oscuro
    case claro

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .automatico: return "Automático"
        case .oscuro: return "Oscuro"
        case .claro: return "Claro"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .automatico: return nil
        case .oscuro: return .dark
        case .claro: return .light
        }
    }
}

/// Forma de la portada en «Ahora suena».
enum ArtworkShape: String, CaseIterable, Identifiable {
    case cuadrada
    case redonda

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .cuadrada: return "Cuadrada"
        case .redonda: return "Redonda"
        }
    }
}

/// Tamaño de la portada en «Ahora suena».
enum ArtworkSize: String, CaseIterable, Identifiable {
    case pequena
    case mediana
    case grande

    var id: String { rawValue }

    var nombre: String {
        switch self {
        case .pequena: return "Pequeña"
        case .mediana: return "Mediana"
        case .grande: return "Grande"
        }
    }

    var puntos: CGFloat {
        switch self {
        case .pequena: return 230
        case .mediana: return 300
        case .grande: return 340
        }
    }
}

/// Ajustes de personalización de Sound.
/// Todo se guarda en UserDefaults y se aplica al instante en la app.
@MainActor
final class AppSettings: ObservableObject {

    @Published var accent: AccentOption {
        didSet { defaults.set(accent.rawValue, forKey: Keys.accent) }
    }
    @Published var theme: ThemeOption {
        didSet { defaults.set(theme.rawValue, forKey: Keys.theme) }
    }
    @Published var artworkShape: ArtworkShape {
        didSet { defaults.set(artworkShape.rawValue, forKey: Keys.artworkShape) }
    }
    @Published var artworkSize: ArtworkSize {
        didSet { defaults.set(artworkSize.rawValue, forKey: Keys.artworkSize) }
    }
    /// Mostrar el botón «Letra» en «Ahora suena».
    @Published var showLyricsButton: Bool {
        didSet { defaults.set(showLyricsButton, forKey: Keys.showLyricsButton) }
    }
    /// Abrir la letra sola al entrar en «Ahora suena».
    @Published var autoOpenLyrics: Bool {
        didSet { defaults.set(autoOpenLyrics, forKey: Keys.autoOpenLyrics) }
    }
    /// Fondo difuminado con los colores de la portada en «Ahora suena».
    @Published var blurredBackground: Bool {
        didSet { defaults.set(blurredBackground, forKey: Keys.blurredBackground) }
    }
    /// Calidad de portada: true = 600x600, false = 300x300 (gasta menos datos).
    @Published var highQualityArtwork: Bool {
        didSet { defaults.set(highQualityArtwork, forKey: Keys.highQualityArtwork) }
    }
    /// Client ID de la app de Spotify Developer del usuario (para sincronizar).
    @Published var spotifyClientID: String {
        didSet { defaults.set(spotifyClientID, forKey: Keys.spotifyClientID) }
    }

    /// Color de acento ya resuelto, para usar en las vistas.
    var accentColor: Color { accent.color }

    /// Tamaño de portada a pedir a la API según la calidad elegida.
    var artworkPixels: Int { highQualityArtwork ? 600 : 300 }

    private let defaults = UserDefaults.standard

    private enum Keys {
        static let accent = "sound.ajustes.acento"
        static let theme = "sound.ajustes.tema"
        static let artworkShape = "sound.ajustes.formaPortada"
        static let artworkSize = "sound.ajustes.tamanoPortada"
        static let showLyricsButton = "sound.ajustes.botonLetra"
        static let autoOpenLyrics = "sound.ajustes.letraAutomatica"
        static let blurredBackground = "sound.ajustes.fondoDifuminado"
        static let highQualityArtwork = "sound.ajustes.portadaAltaCalidad"
        static let spotifyClientID = "sound.spotify.clientID"
    }

    init() {
        accent = AccentOption(rawValue: defaults.string(forKey: Keys.accent) ?? "") ?? .rosa
        theme = ThemeOption(rawValue: defaults.string(forKey: Keys.theme) ?? "") ?? .oscuro
        artworkShape = ArtworkShape(rawValue: defaults.string(forKey: Keys.artworkShape) ?? "") ?? .cuadrada
        artworkSize = ArtworkSize(rawValue: defaults.string(forKey: Keys.artworkSize) ?? "") ?? .mediana
        showLyricsButton = defaults.object(forKey: Keys.showLyricsButton) as? Bool ?? true
        autoOpenLyrics = defaults.object(forKey: Keys.autoOpenLyrics) as? Bool ?? false
        blurredBackground = defaults.object(forKey: Keys.blurredBackground) as? Bool ?? true
        highQualityArtwork = defaults.object(forKey: Keys.highQualityArtwork) as? Bool ?? true
        spotifyClientID = defaults.string(forKey: Keys.spotifyClientID) ?? ""
    }
}
