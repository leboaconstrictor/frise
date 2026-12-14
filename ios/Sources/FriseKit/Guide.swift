import Foundation

/// Mise en route : à partir de quelques réponses (naissance, lieux, études, amours, moments),
/// on construit une première frise et on propose des chapitres.
public struct GuideAnswers: Sendable, Hashable {
    public struct Row: Sendable, Hashable, Identifiable {
        public var id = UUID()
        public var title = ""
        public var from: Int? = nil
        public var to: Int? = nil
        public init(title: String = "", from: Int? = nil, to: Int? = nil) { self.title = title; self.from = from; self.to = to }
    }
    public struct MomentRow: Sendable, Hashable, Identifiable {
        public var id = UUID()
        public var title = ""
        public var date: Day? = nil
        public init(title: String = "", date: Day? = nil) { self.title = title; self.date = date }
    }
    public var birth: Day? = nil
    public var places: [Row] = [Row()]
    public var work: [Row] = [Row()]
    public var love: [Row] = []
    public var moments: [MomentRow] = [MomentRow()]
    public init() {}
}

public struct SuggestedEra: Sendable, Hashable, Identifiable {
    public var id = UUID()
    public var title: String
    public var start: Day
    public var end: Day?
    public var hue: Double
    public var mood: Mood? = nil
}

public enum Guide {
    static func arcs(_ rows: [GuideAnswers.Row], lane: String, birth: Day) -> [Arc] {
        rows.compactMap { r in
            let t = r.title.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !t.isEmpty, let a = r.from, let s = (a == birth.year ? birth : Day(y: a, m: 1, d: 1)) else { return nil }
            var end = r.to.flatMap { Day(y: $0, m: 1, d: 1) }
            if let e = end, e <= s { end = Day(y: a, m: 12, d: 1) }
            return Arc(laneId: lane, title: t, start: s, end: end)
        }
    }

    /// Chapitres proposés : enfance, adolescence, puis un chapitre par grand déménagement après 18 ans.
    public static func suggestEras(_ g: GuideAnswers, today: Day) -> [SuggestedEra] {
        guard let birth = g.birth else { return [] }
        let at = { (age: Int) in Day(y: birth.year + age, m: 9, d: 1)! }
        let places = arcs(g.places, lane: "p", birth: birth).sorted { $0.start < $1.start }
        var cuts = [birth, at(11), at(18)]
        for p in places where p.start.serial > at(18).serial + 182 { cuts.append(p.start) }
        cuts = cuts.filter { $0.serial < today.serial - 91 }.sorted()
        var kept: [Day] = []
        for c in cuts where kept.last.map({ c.serial - $0.serial > 328 }) ?? true { kept.append(c) }
        return kept.enumerated().map { i, s in
            let e = i + 1 < kept.count ? kept[i + 1] : nil
            let mid = (s.serial + (e ?? today).serial) / 2
            let title: String
            if i == 0 { title = "Enfance" }
            else if i == 1 && s == at(11) { title = "Adolescence" }
            else if let p = places.last(where: { $0.start.serial <= mid && $0.end(or: today).serial >= mid }) { title = "Les années \(p.title)" }
            else { title = i == 2 ? "Les premières années adultes" : "Chapitre \(i + 1)" }
            return SuggestedEra(title: title, start: s, end: e, hue: eraHues[i % eraHues.count])
        }
    }

    /// La frise finale.
    public static func build(_ g: GuideAnswers, eras: [SuggestedEra]) -> Frise? {
        guard let birth = g.birth else { return nil }
        let lanes = defaultLanes()
        let (m, p, w, a) = (lanes[0].id, lanes[1].id, lanes[2].id, lanes[3].id)
        var f = Frise(birth: birth, lanes: lanes)
        f.eras = eras.map { Era(title: $0.title.trimmingCharacters(in: .whitespaces).isEmpty ? "Sans titre" : $0.title, start: $0.start, end: $0.end, hue: $0.hue, mood: $0.mood) }
        f.arcs = arcs(g.places, lane: p, birth: birth) + arcs(g.work, lane: w, birth: birth) + arcs(g.love, lane: a, birth: birth)
        f.events = [Moment(laneId: m, title: "Naissance", date: birth)] + g.moments.compactMap { r in
            let t = r.title.trimmingCharacters(in: .whitespaces)
            guard !t.isEmpty, let d = r.date else { return nil }
            return Moment(laneId: m, title: t, date: d)
        }
        return f
    }
}
