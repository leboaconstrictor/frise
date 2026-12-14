import SwiftUI
import FriseKit

/// La frise dessinée : pincer pour zoomer, glisser pour voyager dans le temps (et dans les pistes),
/// toucher un élément pour l'ouvrir. Verticale (plan de métro) ou horizontale.
struct FriseTimeline: View {
    let frise: Frise
    let today: Day
    let vertical: Bool
    @Binding var viewport: Viewport
    @Binding var cross: CGFloat
    var selected: ItemRef?
    var onTap: (ItemRef?, Double) -> Void

    @Environment(\.palette) private var pal
    @State private var pinchBase: Viewport?
    @State private var dragBase: (Viewport, CGFloat)?

    var body: some View {
        GeometryReader { geo in
            let layout = TimelineLayout(frise, vp: viewport, size: geo.size, vertical: vertical, cross: cross, today: today)
            let L = vertical ? geo.size.height : geo.size.width
            Canvas(rendersAsynchronously: false) { ctx, size in draw(layout, ctx: &ctx, size: size) }
                .contentShape(Rectangle())
                .gesture(pan(layout, L: L, size: geo.size).simultaneously(with: pinch(L: L)))
                .onTapGesture(count: 2, coordinateSpace: .local) { p in
                    withAnimation(.snappy) { zoom(by: 2.2, at: vertical ? p.y : p.x, L: L) }
                }
                .onTapGesture(coordinateSpace: .local) { p in
                    onTap(layout.hit(p), viewport.day(at: vertical ? p.y : p.x, L))
                }
                .accessibilityElement(children: .contain)
                .accessibilityLabel("Frise")
                .accessibilityChildren { accessibilityItems(layout) }
                .accessibilityZoomAction { a in
                    withAnimation { zoom(by: a.direction == .zoomIn ? 2 : 0.5, at: L / 2, L: L) }
                }
        }
        .clipped()
    }

    var lifeRange: ClosedRange<Double> { Double(frise.birth.serial)...Double(today.serial) }
    var maxSpan: Double { max(Double(today.serial - frise.birth.serial) * 1.25, 3650) }

    func zoom(by k: Double, at anchor: CGFloat, L: CGFloat) {
        viewport.zoom(by: k, around: anchor, length: L, maxSpan: maxSpan)
        viewport.clamp(life: lifeRange)
    }

    func pinch(L: CGFloat) -> some Gesture {
        MagnifyGesture(minimumScaleDelta: 0.01)
            .onChanged { v in
                let base = pinchBase ?? viewport
                if pinchBase == nil { pinchBase = base }
                var next = base
                let anchor = vertical ? v.startLocation.y : v.startLocation.x
                next.zoom(by: v.magnification, around: anchor, length: L, maxSpan: maxSpan)
                next.clamp(life: lifeRange)
                viewport = next
            }
            .onEnded { _ in pinchBase = nil }
    }

    func pan(_ layout: TimelineLayout, L: CGFloat, size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 6)
            .onChanged { v in
                if pinchBase != nil { return }
                let base = dragBase ?? (viewport, cross)
                if dragBase == nil { dragBase = base }
                let along = vertical ? v.translation.height : v.translation.width
                let across = vertical ? v.translation.width : v.translation.height
                var next = base.0
                next.start = base.0.start - Double(along / max(L, 1)) * base.0.span
                next.clamp(life: lifeRange)
                viewport = next
                let room = (vertical ? size.width * 0.42 : size.height) - (vertical ? 120 : 140)
                cross = min(max(base.1 - across, 0), max(0, layout.contentExtent - room))
            }
            .onEnded { v in
                dragBase = nil
                // Petit élan : on prolonge le mouvement, puis on s'arrête en douceur.
                let vel = vertical ? v.predictedEndTranslation.height - v.translation.height : v.predictedEndTranslation.width - v.translation.width
                guard abs(vel) > 40 else { return }
                withAnimation(.easeOut(duration: 0.45)) {
                    viewport.start -= Double(vel * 0.6 / max(L, 1)) * viewport.span
                    viewport.clamp(life: lifeRange)
                }
            }
    }

    // MARK: Dessin

    func draw(_ l: TimelineLayout, ctx: inout GraphicsContext, size: CGSize) {
        let v = l.vertical
        let L = v ? size.height : size.width

        // Bandes de couleur des ères en fond, très légères
        for e in l.eras {
            let r = v ? CGRect(x: e.rect.maxX, y: e.rect.minY, width: size.width, height: e.rect.height)
                      : CGRect(x: e.rect.minX, y: e.rect.maxY, width: e.rect.width, height: size.height)
            ctx.fill(Path(r), with: .color(pal.band(e.hue)))
        }

        // Graduations
        for t in l.ticks where t.pos > -30 && t.pos < L + 30 && !(v && abs(t.pos - l.todayPos) < 14) {
            let line = Path { p in
                if v { p.move(to: CGPoint(x: TimelineLayout.tickW - 6, y: t.pos)); p.addLine(to: CGPoint(x: size.width, y: t.pos)) }
                else { p.move(to: CGPoint(x: t.pos, y: 16)); p.addLine(to: CGPoint(x: t.pos, y: size.height)) }
            }
            ctx.stroke(line, with: .color(pal.hairline), lineWidth: t.major ? 1 : 0.5)
            let txt = ctx.resolve(Text(t.text).font(.system(size: 11, weight: t.major ? .semibold : .regular).monospacedDigit()).foregroundStyle(pal.muted))
            if v { ctx.draw(txt, at: CGPoint(x: TimelineLayout.tickW - 10, y: t.pos), anchor: .trailing) }
            else { ctx.draw(txt, at: CGPoint(x: t.pos + 4, y: 2), anchor: .topLeading) }
        }

        // Ères
        for e in l.eras {
            let shape = Path(roundedRect: e.rect, cornerRadius: v ? 8 : 10, style: .continuous)
            ctx.fill(shape, with: .linearGradient(Gradient(colors: [pal.eraTop(e.hue), pal.eraBottom(e.hue)]),
                                                  startPoint: e.rect.origin, endPoint: CGPoint(x: e.rect.maxX, y: e.rect.maxY)))
            if selected == e.ref { ctx.stroke(shape, with: .color(pal.eraInk(e.hue).opacity(0.6)), lineWidth: 2.5) }
            let eraStyle = { (t: Text) in t.font(.system(size: v ? 13 : 15, weight: .semibold)).foregroundStyle(pal.eraInk(e.hue)) }
            if v {
                let visTop = max(e.rect.minY, 0), visBot = min(e.rect.maxY, L)
                guard let title = fit(ctx, e.title, width: visBot - visTop - 20, style: eraStyle) else { continue }
                var c2 = ctx
                c2.translateBy(x: e.rect.midX, y: visTop + 10)
                c2.rotate(by: .degrees(90))
                c2.draw(title, at: .zero, anchor: .leading)
            } else {
                let visL = max(e.rect.minX, 0) + 12, visR = min(e.rect.maxX, L) - 12
                guard let title = fit(ctx, e.title, width: visR - visL, style: eraStyle) else { continue }
                var c2 = ctx
                c2.clip(to: Path(CGRect(x: visL, y: e.rect.minY, width: visR - visL, height: e.rect.height)))
                c2.draw(title, at: CGPoint(x: visL, y: e.rect.midY - 8), anchor: .leading)
                if let era = frise.eras.first(where: { .era($0.id) == e.ref }) {
                    c2.draw(ctx.resolve(Text(Day.range(era.start, era.end)).font(.system(size: 11)).foregroundStyle(pal.eraInk(e.hue).opacity(0.7))),
                            at: CGPoint(x: visL, y: e.rect.midY + 10), anchor: .leading)
                }
            }
        }

        // Courbe d'humeur
        if l.mood.count > 1 {
            var path = Path()
            path.addLines(l.mood)
            let mid = v ? CGPoint(x: l.moodBand.midX, y: 0) : CGPoint(x: 0, y: l.moodBand.midY)
            var axis = Path()
            if v { axis.move(to: CGPoint(x: mid.x, y: 0)); axis.addLine(to: CGPoint(x: mid.x, y: L)) }
            else { axis.move(to: CGPoint(x: 0, y: mid.y)); axis.addLine(to: CGPoint(x: L, y: mid.y)) }
            ctx.stroke(axis, with: .color(pal.hairline), style: StrokeStyle(lineWidth: 1, dash: [2, 4]))
            let grad = Gradient(colors: [pal.mood(.veryHard), pal.mood(.neutral), pal.mood(.bright)])
            let (a, b) = v ? (CGPoint(x: l.moodBand.minX, y: 0), CGPoint(x: l.moodBand.maxX, y: 0))
                           : (CGPoint(x: 0, y: l.moodBand.maxY), CGPoint(x: 0, y: l.moodBand.minY))
            ctx.stroke(path, with: .linearGradient(grad, startPoint: a, endPoint: b), style: StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
        }

        // Pistes : nom de la piste (en horizontal), arcs, moments
        if !v {
            for m in l.lanes {
                let t = ctx.resolve(Text(m.lane.name.uppercased()).font(.system(size: 10, weight: .semibold)).kerning(0.6).foregroundStyle(pal.lane(m.lane.hue)))
                ctx.draw(t, at: CGPoint(x: 12, y: m.rect.minY + 2), anchor: .topLeading)
            }
        }
        for a in l.arcs {
            let shape = Path(roundedRect: a.rect, cornerRadius: v ? 4.5 : 6, style: .continuous)
            let col = pal.lane(a.hue)
            if a.ongoing {
                let (s, e) = v ? (CGPoint(x: 0, y: a.rect.minY), CGPoint(x: 0, y: a.rect.maxY)) : (CGPoint(x: a.rect.minX, y: 0), CGPoint(x: a.rect.maxX, y: 0))
                ctx.fill(shape, with: .linearGradient(Gradient(stops: [.init(color: col, location: 0), .init(color: col, location: max(0, 1 - 56 / max(v ? a.rect.height : a.rect.width, 1))), .init(color: col.opacity(0.08), location: 1)]), startPoint: s, endPoint: e))
            } else { ctx.fill(shape, with: .color(col)) }
            if selected == a.ref { ctx.stroke(Path(roundedRect: a.rect.insetBy(dx: -3, dy: -3), cornerRadius: 8), with: .color(col), lineWidth: 2) }
            if !v {
                let visL = max(a.rect.minX, 0) + 8, visR = min(a.rect.maxX, L) - 6
                if let t = fit(ctx, a.title, width: visR - visL, style: { $0.font(.system(size: 12, weight: .semibold)).foregroundStyle(.white) }) {
                    ctx.draw(t, at: CGPoint(x: visL, y: a.rect.midY), anchor: .leading)
                }
            }
        }
        // Liens vers les étiquettes (vertical)
        for lab in l.labels where v {
            var p = Path()
            p.move(to: lab.anchor)
            p.addCurve(to: CGPoint(x: lab.rect.minX - 4, y: lab.rect.minY + 9),
                       control1: CGPoint(x: lab.anchor.x + 30, y: lab.anchor.y),
                       control2: CGPoint(x: lab.rect.minX - 30, y: lab.rect.minY + 9))
            ctx.stroke(p, with: .color(pal.lane(lab.hue).opacity(0.35)), lineWidth: 1)
        }
        for m in l.moments {
            let r = CGRect(x: m.rect.midX - 5.5, y: m.rect.midY - 5.5, width: 11, height: 11)
            ctx.fill(Path(ellipseIn: r.insetBy(dx: -2, dy: -2)), with: .color(pal.bg))
            ctx.fill(Path(ellipseIn: r), with: .color(pal.lane(m.hue)))
            if selected == m.ref { ctx.stroke(Path(ellipseIn: r.insetBy(dx: -4, dy: -4)), with: .color(pal.lane(m.hue)), lineWidth: 2) }
        }
        for lab in l.labels {
            let style = { (t: Text) in t.font(.system(size: v ? 13.5 : 12, weight: v ? .semibold : .medium)).foregroundStyle(pal.ink) }
            // En horizontal, un titre de moment s'affiche en entier ou pas du tout (il revient en zoomant).
            let full = ctx.resolve(style(Text(lab.text)))
            guard let t = v ? fit(ctx, lab.text, width: lab.rect.width, style: style)
                            : (full.measure(in: CGSize(width: 4000, height: 40)).width <= lab.rect.width ? full : nil) else { continue }
            var c2 = ctx
            c2.clip(to: Path(lab.rect.insetBy(dx: 0, dy: -4)))
            c2.draw(t, at: CGPoint(x: lab.rect.minX, y: lab.rect.minY + (v ? 9 : 8)), anchor: .leading)
            if v, !lab.sub.isEmpty {
                c2.draw(ctx.resolve(Text(lab.sub).font(.system(size: 11)).foregroundStyle(pal.muted)), at: CGPoint(x: lab.rect.minX, y: lab.rect.minY + 25), anchor: .leading)
            }
        }

        // Aujourd'hui
        if l.todayPos > -10 && l.todayPos < L + 10 {
            var p = Path()
            if v { p.move(to: CGPoint(x: TimelineLayout.tickW, y: l.todayPos)); p.addLine(to: CGPoint(x: size.width, y: l.todayPos)) }
            else { p.move(to: CGPoint(x: l.todayPos, y: 16)); p.addLine(to: CGPoint(x: l.todayPos, y: size.height)) }
            ctx.stroke(p, with: .color(pal.accent.opacity(0.7)), style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
            let t = ctx.resolve(Text(v ? "Auj." : "Aujourd’hui").font(.system(size: 10, weight: .bold)).foregroundStyle(pal.accent))
            if v { ctx.draw(t, at: CGPoint(x: TimelineLayout.tickW - 6, y: l.todayPos), anchor: .trailing) }
            else { ctx.draw(t, at: CGPoint(x: l.todayPos - 4, y: size.height - 4), anchor: .bottomTrailing) }
        }
    }

    /// Texte qui tient dans `width` : entier, ou raccourci avec « … ». `nil` si même 3 lettres ne tiennent pas.
    func fit(_ ctx: GraphicsContext, _ s: String, width: CGFloat, style: (Text) -> Text) -> GraphicsContext.ResolvedText? {
        let full = ctx.resolve(style(Text(s)))
        if full.measure(in: CGSize(width: 4000, height: 100)).width <= width { return full }
        let chars = Array(s)
        var lo = 0, hi = chars.count
        while lo < hi {
            let mid = (lo + hi + 1) / 2
            let t = ctx.resolve(style(Text(String(chars[..<mid]).trimmingCharacters(in: .whitespaces) + "…")))
            if t.measure(in: CGSize(width: 4000, height: 100)).width <= width { lo = mid } else { hi = mid - 1 }
        }
        return lo >= 3 ? ctx.resolve(style(Text(String(chars[..<lo]).trimmingCharacters(in: .whitespaces) + "…"))) : nil
    }

    // MARK: VoiceOver : chaque élément visible est un bouton, dans l'ordre chronologique.

    @ViewBuilder func accessibilityItems(_ l: TimelineLayout) -> some View {
        let items = (l.eras + l.arcs + l.moments).filter { $0.rect.intersects(CGRect(origin: .zero, size: l.size)) }
            .sorted { (l.vertical ? $0.rect.minY : $0.rect.minX) < (l.vertical ? $1.rect.minY : $1.rect.minX) }
        ZStack(alignment: .topLeading) {
            ForEach(items) { it in
                Rectangle()
                    .frame(width: max(it.rect.width, 22), height: max(it.rect.height, 22))
                    .position(x: it.rect.midX, y: it.rect.midY)
                    .accessibilityLabel(it.accessibility)
                    .accessibilityAddTraits(.isButton)
                    .accessibilityHint("Touche deux fois pour ouvrir.")
                    .accessibilityAction { onTap(it.ref, 0) }
            }
        }
    }
}
