import Foundation

/// Modifications de la frise. Toutes pures (pas d'horloge cachée) pour être testables.
public extension Frise {
    func lane(_ id: String) -> Lane { lanes.first { $0.id == id } ?? lanes.first ?? Lane(id: "", name: "", hue: 22) }
    var sortedEras: [Era] { eras.sorted { $0.start < $1.start } }
    func era(at day: Day, today: Day) -> Era? { sortedEras.last { $0.start <= day && day <= $0.end(or: today) } }

    func contains(_ ref: ItemRef) -> Bool {
        switch ref {
        case .era(let i): eras.contains { $0.id == i }
        case .arc(let i): arcs.contains { $0.id == i }
        case .moment(let i): events.contains { $0.id == i }
        case .lane(let i): lanes.contains { $0.id == i }
        }
    }

    func title(of ref: ItemRef) -> String {
        switch ref {
        case .era(let i): eras.first { $0.id == i }?.title ?? ""
        case .arc(let i): arcs.first { $0.id == i }?.title ?? ""
        case .moment(let i): events.first { $0.id == i }?.title ?? ""
        case .lane(let i): lanes.first { $0.id == i }?.name ?? ""
        }
    }

    /// Supprime un élément. Supprimer une piste supprime ce qu'elle contient (il en reste toujours une).
    mutating func remove(_ ref: ItemRef) {
        switch ref {
        case .era(let i): eras.removeAll { $0.id == i }
        case .arc(let i): arcs.removeAll { $0.id == i }
        case .moment(let i): events.removeAll { $0.id == i }
        case .lane(let i):
            guard lanes.count > 1 else { return }
            lanes.removeAll { $0.id == i }
            arcs.removeAll { $0.laneId == i }
            events.removeAll { $0.laneId == i }
        }
        sample = nil
    }

    // MARK: Création

    @discardableResult
    mutating func newEra(at day: Day, today: Day) -> Era {
        let start = day.startOfMonth
        let e = Era(title: "", start: start, end: min(start.adding(years: 2), max(start, today)), hue: unusedHue(eraHues, eras.map(\.hue)))
        eras.append(e); sample = nil
        return e
    }
    @discardableResult
    mutating func newArc(at day: Day, laneId: String? = nil, today: Day) -> Arc {
        let start = day.startOfMonth
        let lid = laneId ?? (lanes.count > 1 ? lanes[1].id : lanes[0].id)
        let a = Arc(laneId: lid, title: "", start: start, end: min(start.adding(years: 1), max(start, today)))
        arcs.append(a); sample = nil
        return a
    }
    @discardableResult
    mutating func addMoment(_ day: Day, title: String = "", laneId: String? = nil, mood: Mood? = nil) -> Moment {
        let m = Moment(laneId: laneId ?? lanes[0].id, title: title, date: day, mood: mood)
        events.append(m); sample = nil
        return m
    }
    @discardableResult
    mutating func newLane(name: String = "Nouvelle piste") -> Lane {
        let l = Lane(name: name, hue: unusedHue(laneHues, lanes.map(\.hue)))
        lanes.append(l); sample = nil
        return l
    }

    /// Le bilan du mois : un moment daté du dernier jour du mois (ou d'aujourd'hui), avec une humeur.
    @discardableResult
    mutating func checkin(_ mood: Mood, year: Int, month: Int, today: Day) -> Moment {
        let end = min(today, Day(y: year, m: month, d: 1)!.endOfMonth)
        return addMoment(end, title: "Bilan de \(monthNames[month - 1])", mood: mood)
    }

    // MARK: Mise en page

    /// Répartit les arcs d'une piste en rangées sans chevauchement (le plus long d'abord en haut).
    func arcRows(lane laneId: String, today: Day) -> [[Arc]] {
        var rows: [[Arc]] = [], ends: [Day] = []
        for a in arcs.filter({ $0.laneId == laneId }).sorted(by: { $0.start < $1.start }) {
            if let i = ends.firstIndex(where: { $0 <= a.start }) { rows[i].append(a); ends[i] = a.end(or: today) }
            else { rows.append([a]); ends.append(a.end(or: today)) }
        }
        return rows
    }

    /// Période d'au moins 2 ans (après 4 ans de vie) qu'aucun arc ne raconte.
    func findGap(today: Day) -> (from: Day, to: Day)? {
        let from = birth.adding(years: 4), to = today.adding(months: -6)
        var cur = from
        for a in arcs.sorted(by: { $0.start < $1.start }) {
            if a.start.serial - cur.serial >= 730, cur < to { return (cur, min(a.start, to)) }
            cur = max(cur, a.end(or: today))
        }
        return to.serial - cur.serial >= 730 ? (cur, to) : nil
    }
}

// MARK: Courbe d'humeur

public struct MoodCurve: Sendable {
    struct P { let t: Double; let v: Double }
    let base: [P], events: [P]
    public let isEmpty: Bool

    public init(_ f: Frise, today: Day) {
        var b: [P] = [], e: [P] = []
        for era in f.eras { if let m = era.mood {
            let s = Double(era.start.serial), en = Double(era.end(or: today).serial), du = en - s
            b.append(P(t: s + du * 0.2, v: Double(m.rawValue))); b.append(P(t: en - du * 0.2, v: Double(m.rawValue)))
        } }
        for v in f.events { if let m = v.mood { e.append(P(t: Double(v.date.serial), v: Double(m.rawValue))) } }
        base = b.sorted { $0.t < $1.t }; events = e.sorted { $0.t < $1.t }
        isEmpty = base.count + events.count < 2
    }

    /// Humeur entre −2 et 2 au jour `t` (en jours). `spread` : largeur des vagues autour des moments.
    public func value(at t: Double, spread: Double) -> Double {
        var v = 0.0
        if let first = base.first, let last = base.last {
            if t <= first.t { v = first.v } else if t >= last.t { v = last.v }
            else { for i in 1..<base.count where t <= base[i].t {
                let a = base[i - 1], c = base[i], k = (t - a.t) / max(c.t - a.t, 1e-9)
                v = a.v + (c.v - a.v) * (1 - cos(.pi * k)) / 2; break
            } }
        }
        var best = 0.0, target = v
        for e in events { let w = exp(-pow((t - e.t) / spread, 2)); if w > best { best = w; target = e.v } }
        return v + (target - v) * best
    }
}
