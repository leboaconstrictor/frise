import SwiftUI
import FriseKit

/// Ce que montre l'écran : du jour `start` sur `span` jours, le long de l'axe du temps.
public struct Viewport: Equatable, Sendable {
    public var start: Double
    public var span: Double
    public static let minSpan = 20.0

    func pos(_ day: Double, _ length: CGFloat) -> CGFloat { CGFloat((day - start) / span) * length }
    func day(at p: CGFloat, _ length: CGFloat) -> Double { start + Double(p / max(length, 1)) * span }
    var daysPerPoint: (CGFloat) -> Double { { span / Double(max($0, 1)) } }

    /// Toute la vie, avec un peu de marge.
    static func overview(_ f: Frise, today: Day) -> Viewport { fit(Double(f.birth.serial), Double(today.serial)) }
    static func fit(_ a: Double, _ b: Double) -> Viewport {
        let span = max(b - a, minSpan), pad = span * 0.04
        return Viewport(start: a - pad, span: span + 2 * pad)
    }

    mutating func zoom(by factor: Double, around anchor: CGFloat, length: CGFloat, maxSpan: Double) {
        let d = day(at: anchor, length)
        let newSpan = min(max(span / factor, Self.minSpan), maxSpan)
        start = d - Double(anchor / max(length, 1)) * newSpan
        span = newSpan
    }
    mutating func clamp(life: ClosedRange<Double>) {
        let lo = life.lowerBound - span * 0.5, hi = life.upperBound + span * 0.5 - span
        start = min(max(start, lo), max(lo, hi))
    }
}

/// Tout ce qu'il faut dessiner, calculé une fois par image : le dessin et le toucher utilisent
/// les mêmes rectangles, et les éléments visibles sont exposés à VoiceOver.
struct TimelineLayout {
    enum Kind { case era, arc, moment }
    struct Item: Identifiable {
        let ref: ItemRef
        let kind: Kind
        var rect: CGRect
        let hue: Double
        let title: String
        let accessibility: String
        var ongoing = false
        var id: String { ref.id }
    }
    struct Label { let text: String; let sub: String; let rect: CGRect; let hue: Double; let anchor: CGPoint; let ref: ItemRef }
    struct Tick { let pos: CGFloat; let text: String; let major: Bool }
    struct LaneMark { let lane: Lane; let rect: CGRect }

    var vertical: Bool
    var size: CGSize
    var eras: [Item] = []
    var arcs: [Item] = []
    var moments: [Item] = []
    var labels: [Label] = []
    var ticks: [Tick] = []
    var lanes: [LaneMark] = []
    var mood: [CGPoint] = []
    var moodBand: CGRect = .zero
    var todayPos: CGFloat = 0
    var contentExtent: CGFloat = 0     // longueur dans l'axe transversal, pour faire défiler les pistes

    static let tickW: CGFloat = 38, ribbon: CGFloat = 30, moodW: CGFloat = 24
    static let eraH: CGFloat = 58, moodH: CGFloat = 34, rowH: CGFloat = 22, momentH: CGFloat = 24

    init(_ f: Frise, vp: Viewport, size: CGSize, vertical: Bool, cross: CGFloat, today: Day) {
        self.vertical = vertical
        self.size = size
        let L = vertical ? size.height : size.width
        let P = { (d: Day) in vp.pos(Double(d.serial), L) }
        let todayD = today
        todayPos = P(today)
        func rect(along a: CGFloat, _ b: CGFloat, across c: CGFloat, _ w: CGFloat) -> CGRect {
            vertical ? CGRect(x: c, y: a, width: w, height: b - a) : CGRect(x: a, y: c, width: b - a, height: w)
        }
        let visible = { (a: CGFloat, b: CGFloat) in b >= -40 && a <= L + 40 }

        // Graduations
        let years = vp.span / 365.25
        let step: Int = years > 70 ? 10 : years > 30 ? 5 : years > 12 ? 2 : 1
        let first = Day(serial: Int(vp.start)).year, last = Day(serial: Int(vp.start + vp.span)).year + 1
        if years > 2.5 {
            for y in stride(from: first - first % step, through: last, by: step) {
                guard let d = Day(y: max(1, y), m: 1, d: 1) else { continue }
                ticks.append(Tick(pos: P(d), text: String(y), major: y % (step * 5) == 0 || step == 1))
            }
        } else {
            let mStep = years > 1 ? 3 : 1
            var d = Day(serial: Int(vp.start)).startOfMonth
            while Double(d.serial) <= vp.start + vp.span {
                if (d.month - 1) % mStep == 0 { ticks.append(Tick(pos: P(d), text: d.month == 1 ? String(d.year) : monthShort[d.month - 1], major: d.month == 1)) }
                d = d.adding(months: 1)
            }
        }

        // Ères
        let eraC: CGFloat = vertical ? Self.tickW : 22
        let eraW: CGFloat = vertical ? Self.ribbon : Self.eraH
        for e in f.sortedEras {
            let a = P(e.start), b = P(e.end(or: todayD))
            guard visible(a, b) else { continue }
            var it = Item(ref: .era(e.id), kind: .era, rect: rect(along: a, max(b, a + 2), across: eraC, eraW), hue: e.hue, title: e.title.isEmpty ? "Sans titre" : e.title,
                          accessibility: "Ère « \(e.title.isEmpty ? "sans titre" : e.title) », \(Self.spanText(e.start, e.end))\(e.mood.map { ", vécue : \($0.label)" } ?? "")")
            it.ongoing = e.isOngoing
            eras.append(it)
        }

        // Courbe d'humeur
        var c = eraC + eraW + 4
        if f.moodVisible {
            let curve = MoodCurve(f, today: todayD)
            if !curve.isEmpty {
                let w = vertical ? Self.moodW : Self.moodH
                moodBand = rect(along: 0, L, across: c, w)
                let a0 = max(P(f.birth), 0), a1 = min(P(todayD), L)
                if a1 > a0 {
                    let spread = max(0.3 * 365.25, 14 * vp.span / Double(L))
                    var p = a0
                    while p <= a1 {
                        let v = curve.value(at: vp.day(at: p, L), spread: spread)
                        let off = CGFloat(-v / 2) * (w / 2 - 4)
                        mood.append(vertical ? CGPoint(x: c + w / 2 - off, y: p) : CGPoint(x: p, y: c + w / 2 + off))
                        p += 3
                    }
                }
                c += w + 6
            }
        }

        // Pistes
        let crossStart = c
        c -= cross
        var labelCands: [(pos: CGFloat, anchor: CGPoint, text: String, sub: String, hue: Double, ref: ItemRef, prio: Int)] = []
        for lane in f.lanes {
            let rows = f.arcRows(lane: lane.id, today: todayD)
            let evs = f.events.filter { $0.laneId == lane.id }
            if rows.isEmpty && evs.isEmpty { continue }
            let headerH: CGFloat = vertical ? 0 : 18
            let rowW: CGFloat = vertical ? 7 : Self.rowH
            let gap: CGFloat = vertical ? 3 : 4
            let laneStart = c
            c += headerH
            for row in rows {
                for a in row {
                    let s = P(a.start), e = P(a.end(or: todayD))
                    guard visible(s, e) else { continue }
                    var it = Item(ref: .arc(a.id), kind: .arc, rect: rect(along: s, max(e, s + 3), across: c, rowW), hue: lane.hue, title: a.title.isEmpty ? "Sans titre" : a.title,
                                  accessibility: "\(lane.name) : « \(a.title.isEmpty ? "sans titre" : a.title) », \(Self.spanText(a.start, a.end))")
                    it.ongoing = a.isOngoing
                    arcs.append(it)
                    if vertical { labelCands.append((s, CGPoint(x: c + rowW / 2, y: max(s, 0) + 6), it.title, Day.range(a.start, a.end), lane.hue, it.ref, 1)) }
                }
                c += rowW + gap
            }
            // En vertical, les moments sont des stations posées sur la première ligne de leur piste.
            let onLine = vertical && !rows.isEmpty
            if onLine { c = laneStart + headerH + rowW / 2 - 6 }   // centré sur la première ligne
            if !evs.isEmpty {
                let mW: CGFloat = vertical ? 12 : Self.momentH
                for v in evs.sorted(by: { $0.date < $1.date }) {
                    let p = P(v.date)
                    guard visible(p, p) else { continue }
                    let r = vertical ? CGRect(x: c, y: p - 6, width: mW, height: 12) : CGRect(x: p - 6, y: c + (mW - 12) / 2, width: 12, height: 12)
                    let title = v.title.isEmpty ? "Sans titre" : v.title
                    moments.append(Item(ref: .moment(v.id), kind: .moment, rect: r, hue: lane.hue, title: title,
                                        accessibility: "Moment « \(title) », le \(v.date.longText)\(v.mood.map { ", \($0.label)" } ?? "")"))
                    labelCands.append((p, CGPoint(x: r.midX, y: r.midY), title, v.date.longText, lane.hue, .moment(v.id), 2))
                }
                c += mW + gap
            }
            if onLine { c = laneStart + headerH + CGFloat(rows.count) * (rowW + gap) }
            self.lanes.append(LaneMark(lane: lane, rect: rect(along: 0, L, across: laneStart, c - laneStart)))
            c += vertical ? 7 : 10
        }
        contentExtent = c + cross - crossStart

        // Étiquettes : en vertical, une colonne à droite ; on évite les chevauchements et
        // on cache ce qui ne tient pas (ça réapparaît en zoomant).
        if vertical {
            let x0 = c + 12, w = size.width - x0 - 8
            // Plus on voit d'années, moins on tolère de décalage : on évite les traits qui se croisent.
            let tolerance: CGFloat = vp.span > 3650 ? 14 : 40
            var nextFree: CGFloat = -1000
            for cand in labelCands.sorted(by: { $0.pos < $1.pos }) {
                let y = max(cand.pos - 9, nextFree)
                guard y - (cand.pos - 9) <= tolerance, y > -40, y < L + 10, w > 60 else { continue }
                labels.append(Label(text: cand.text, sub: cand.sub, rect: CGRect(x: x0, y: y, width: w, height: 32), hue: cand.hue, anchor: cand.anchor, ref: cand.ref))
                nextFree = y + 36
            }
        } else {
            // En horizontal, le titre d'un moment s'écrit à droite du point s'il y a la place.
            let moms = labelCands.filter { $0.prio == 2 }.sorted { $0.pos < $1.pos }
            for (i, m) in moms.enumerated() {
                let next = moms[(i + 1)...].first { abs($0.anchor.y - m.anchor.y) < 1 }?.pos ?? L + 200
                let room = next - m.pos - 14
                guard room > 50 else { continue }
                labels.append(Label(text: m.text, sub: "", rect: CGRect(x: m.pos + 10, y: m.anchor.y - 8, width: min(room, 200), height: 16), hue: m.hue, anchor: m.anchor, ref: m.ref))
            }
        }
    }

    static func spanText(_ s: Day, _ e: Day?) -> String {
        e.map { "de \($0 == s ? s.longText : s.monthText) à \($0.monthText)" } ?? "depuis \(s.monthText), en cours"
    }

    /// L'élément sous le doigt (les moments d'abord : ils sont les plus petits).
    func hit(_ p: CGPoint) -> ItemRef? {
        for m in moments where m.rect.insetBy(dx: -12, dy: -12).contains(p) { return m.ref }
        for l in labels where l.rect.contains(p) { return l.ref }
        for a in arcs where a.rect.insetBy(dx: vertical ? -6 : -2, dy: vertical ? -2 : -6).contains(p) { return a.ref }
        for e in eras where e.rect.contains(p) { return e.ref }
        return nil
    }
}
