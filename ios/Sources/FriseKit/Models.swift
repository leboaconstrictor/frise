import Foundation

/// Comment une période ou un moment a été vécu. Dessine la courbe d'humeur.
public enum Mood: Int, Codable, CaseIterable, Sendable, Identifiable {
    case veryHard = -2, hard = -1, neutral = 0, good = 1, bright = 2
    public var id: Int { rawValue }
    public var label: String {
        switch self {
        case .veryHard: "Très dur"
        case .hard: "Difficile"
        case .neutral: "Neutre"
        case .good: "Bien"
        case .bright: "Lumineux"
        }
    }
    /// Teinte, saturation, luminosité (mêmes couleurs que la version web).
    public var hsl: (h: Double, s: Double, l: Double) {
        switch self {
        case .veryHard: (228, 0.62, 0.58)
        case .hard: (205, 0.55, 0.62)
        case .neutral: (240, 0.04, 0.65)
        case .good: (45, 0.92, 0.55)
        case .bright: (28, 0.95, 0.56)
        }
    }
}

/// Une piste : une thématique de la vie (Lieux, Études & travail, Amour…).
public struct Lane: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var name: String
    public var hue: Double
    public init(id: String = makeID(), name: String, hue: Double) { self.id = id; self.name = name; self.hue = hue }
}

/// Ce qui a un début et, peut-être, une fin (une ère, un arc).
public protocol TimeSpan {
    var start: Day { get set }
    var end: Day? { get set }
    /// Date de fin mise de côté quand on coche « toujours en cours », pour la retrouver si on décoche.
    var savedEnd: Day? { get set }
}

public extension TimeSpan {
    var isOngoing: Bool { end == nil }
    func end(or today: Day) -> Day { end ?? max(start, today) }
    mutating func setOngoing(_ on: Bool, today: Day) {
        if on {
            if let e = end { savedEnd = e }
            end = nil
        } else if end == nil {
            if let s = savedEnd, s >= start { end = s } else { end = max(start, today) }
            savedEnd = nil
        }
    }
}

/// Un grand chapitre de la vie : l'enfance, les années étudiantes…
public struct Era: Identifiable, Codable, Hashable, Sendable, TimeSpan {
    public var id: String
    public var title: String
    public var start: Day
    public var end: Day?
    public var savedEnd: Day?
    public var hue: Double
    public var mood: Mood?
    public var note: String
    public init(id: String = makeID(), title: String, start: Day, end: Day?, hue: Double, mood: Mood? = nil, note: String = "") {
        self.id = id; self.title = title; self.start = start; self.end = end; self.hue = hue; self.mood = mood; self.note = note
    }
    enum CodingKeys: String, CodingKey { case id, title, start, end, savedEnd = "_end", hue, mood, note }
}

/// Une période sur une piste : une ville, un diplôme, une relation…
public struct Arc: Identifiable, Codable, Hashable, Sendable, TimeSpan {
    public var id: String
    public var laneId: String
    public var title: String
    public var start: Day
    public var end: Day?
    public var savedEnd: Day?
    public var note: String
    public init(id: String = makeID(), laneId: String, title: String, start: Day, end: Day?, note: String = "") {
        self.id = id; self.laneId = laneId; self.title = title; self.start = start; self.end = end; self.note = note
    }
    enum CodingKeys: String, CodingKey { case id, laneId, title, start, end, savedEnd = "_end", note }
}

/// Un jour précis : une rencontre, un départ, une victoire…
public struct Moment: Identifiable, Codable, Hashable, Sendable {
    public var id: String
    public var laneId: String
    public var title: String
    public var date: Day
    public var mood: Mood?
    public var note: String
    public init(id: String = makeID(), laneId: String, title: String, date: Day, mood: Mood? = nil, note: String = "") {
        self.id = id; self.laneId = laneId; self.title = title; self.date = date; self.mood = mood; self.note = note
    }
}

/// Toute la frise. Les noms des champs sont ceux du format web (`events` pour les moments).
public struct Frise: Codable, Hashable, Sendable {
    public var birth: Day
    public var lanes: [Lane]
    public var eras: [Era]
    public var arcs: [Arc]
    public var events: [Moment]
    /// Vrai pour la frise d'exemple, tant que l'utilisateur n'a pas créé la sienne.
    public var sample: Bool?
    /// `false` si l'utilisateur a masqué la courbe d'humeur.
    public var showMood: Bool?

    public init(birth: Day, lanes: [Lane], eras: [Era] = [], arcs: [Arc] = [], events: [Moment] = [], sample: Bool? = nil, showMood: Bool? = nil) {
        self.birth = birth; self.lanes = lanes; self.eras = eras; self.arcs = arcs; self.events = events
        self.sample = sample; self.showMood = showMood
    }

    public var isSample: Bool { sample == true }
    public var moodVisible: Bool { showMood != false }
    public var itemCount: Int { eras.count + arcs.count + events.count }
}

/// Désigne un élément de la frise.
public enum ItemRef: Hashable, Sendable, Identifiable {
    case era(String), arc(String), moment(String), lane(String)
    public var id: String {
        switch self {
        case .era(let i): "era:" + i
        case .arc(let i): "arc:" + i
        case .moment(let i): "event:" + i
        case .lane(let i): "lane:" + i
        }
    }
}

private let idAlphabet = Array("0123456789abcdefghijklmnopqrstuvwxyz")
/// Identifiant court, comme dans la version web.
public func makeID() -> String { String((0..<9).map { _ in idAlphabet.randomElement()! }) }
