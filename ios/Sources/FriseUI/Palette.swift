import SwiftUI
import FriseKit

extension Color {
    /// Couleur à partir de teinte (0–360), saturation et luminosité (0–1), comme `hsl()` en CSS.
    init(h: Double, s: Double, l: Double, opacity: Double = 1) {
        let v = l + s * min(l, 1 - l)
        let sb = v == 0 ? 0 : 2 * (1 - l / v)
        let hh = (h.truncatingRemainder(dividingBy: 360) + 360).truncatingRemainder(dividingBy: 360) / 360
        self.init(hue: hh, saturation: sb, brightness: v, opacity: opacity)
    }
}

/// Les couleurs de Frise, en clair et en sombre (mêmes valeurs que la version web).
struct Palette {
    let dark: Bool
    init(_ scheme: ColorScheme) { dark = scheme == .dark }

    func eraTop(_ h: Double) -> Color { dark ? Color(h: h, s: 0.44, l: 0.50) : Color(h: h, s: 0.64, l: 0.80) }
    func eraBottom(_ h: Double) -> Color { dark ? Color(h: h + 22, s: 0.44, l: 0.40) : Color(h: h + 22, s: 0.64, l: 0.70) }
    func eraInk(_ h: Double) -> Color { dark ? Color(h: h, s: 0.45, l: 0.97) : Color(h: h, s: 0.45, l: 0.19) }
    func band(_ h: Double) -> Color { Color(h: h, s: 0.70, l: 0.60, opacity: dark ? 0.16 : 0.13) }
    func lane(_ h: Double) -> Color { dark ? Color(h: h, s: 0.46, l: 0.52) : Color(h: h, s: 0.52, l: 0.55) }
    func mood(_ m: Mood) -> Color { let c = m.hsl; return Color(h: c.h, s: c.s, l: c.l) }
    var bg: Color { dark ? Color(white: 0.0) : Color(red: 0.98, green: 0.98, blue: 0.99) }
    var ink: Color { dark ? Color(white: 0.96) : Color(red: 0.11, green: 0.11, blue: 0.12) }
    var muted: Color { dark ? Color(white: 0.62) : Color(red: 0.43, green: 0.43, blue: 0.45) }
    var hairline: Color { dark ? Color(white: 1, opacity: 0.12) : Color(white: 0, opacity: 0.08) }
    var accent: Color { dark ? Color(red: 0.04, green: 0.52, blue: 1) : Color(red: 0, green: 0.4, blue: 0.8) }

    func eraGradient(_ h: Double) -> LinearGradient {
        LinearGradient(colors: [eraTop(h), eraBottom(h)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}

struct PaletteKey: EnvironmentKey { static let defaultValue = Palette(.light) }

extension View {
    /// Rend la palette disponible dans tout le sous-arbre, selon le mode clair ou sombre.
    func withPalette() -> some View { modifier(PaletteModifier()) }
}
struct PaletteModifier: ViewModifier {
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View { content.environment(\.palette, Palette(scheme)) }
}
extension EnvironmentValues {
    var palette: Palette {
        get { self[PaletteKey.self] }
        set { self[PaletteKey.self] = newValue }
    }
}

extension Day {
    /// « 2015 – 2020 », « depuis 2024 »
    static func range(_ s: Day, _ e: Day?) -> String {
        guard let e else { return "depuis \(s.monthText)" }
        return s.year == e.year ? s.monthText : "\(s.year) – \(e.year)"
    }
}

/// « 5 ans et 3 mois », « 4 mois »
func durationText(_ a: Day, _ b: Day) -> String {
    let months = max(0, (b.year - a.year) * 12 + b.month - a.month - (b.day < a.day ? 1 : 0))
    let y = months / 12, m = months % 12
    if y == 0 { return m == 0 ? "quelques jours" : "\(m) mois" }
    return m == 0 ? plural(y, "an") : "\(plural(y, "an")) et \(m) mois"
}
