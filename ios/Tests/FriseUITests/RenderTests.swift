import Foundation
import SwiftUI
import Testing
@testable import FriseUI
@testable import FriseKit

let today = Day(iso: "2026-12-14")!

@MainActor
@Suite("Frise dessinée")
struct LayoutTests {
    let f = Frise.sample()

    @Test(arguments: [true, false])
    func toucherUneEreLOuvre(vertical: Bool) {
        let size = vertical ? CGSize(width: 390, height: 640) : CGSize(width: 844, height: 300)
        let l = TimelineLayout(f, vp: .overview(f, today: today), size: size, vertical: vertical, cross: 0, today: today)
        #expect(l.eras.count == 5)
        for e in l.eras { #expect(l.hit(CGPoint(x: e.rect.midX, y: e.rect.midY)) == e.ref) }
        for m in l.moments { if let h = l.hit(CGPoint(x: m.rect.midX, y: m.rect.midY)), case .moment = h {} else { Issue.record("moment non touchable") } }
    }

    @Test func lesEtiquettesNeSeChevauchentPas() {
        for span in [12000.0, 4000, 900] {
            var vp = Viewport.overview(f, today: today); vp.span = span
            vp.start = Double(Day(iso: "2018-01-01")!.serial) - span / 2
            let l = TimelineLayout(f, vp: vp, size: CGSize(width: 390, height: 640), vertical: true, cross: 0, today: today)
            for (a, b) in zip(l.labels, l.labels.dropFirst()) { #expect(!a.rect.intersects(b.rect)) }
        }
    }

    @Test func zoomerMontreDavantage() {
        var vp = Viewport.overview(f, today: today)
        let far = TimelineLayout(f, vp: vp, size: CGSize(width: 390, height: 640), vertical: true, cross: 0, today: today)
        vp.zoom(by: 6, around: 320, length: 640, maxSpan: 1e6)
        let near = TimelineLayout(f, vp: vp, size: CGSize(width: 390, height: 640), vertical: true, cross: 0, today: today)
        #expect(vp.span < 12000 / 5)
        #expect(near.labels.count > 0 && far.labels.count > 0)
    }

    @Test func voiceOverDecritLesElements() {
        let l = TimelineLayout(f, vp: .overview(f, today: today), size: CGSize(width: 390, height: 640), vertical: true, cross: 0, today: today)
        #expect(l.eras[0].accessibility == "Ère « Enfance », de mars 1997 à septembre 2009, vécue : Bien")
        #expect(l.moments.contains { $0.accessibility.hasPrefix("Moment « Bac », le 6 juillet 2015") })
    }

    @Test func leZoomResteDansLaVie() {
        var vp = Viewport.overview(f, today: today)
        vp.start -= 1e6
        vp.clamp(life: Double(f.birth.serial)...Double(today.serial))
        #expect(vp.start + vp.span > Double(f.birth.serial))
        vp.zoom(by: 1e9, around: 100, length: 400, maxSpan: 1e6)
        #expect(vp.span == Viewport.minSpan)
    }
}

/// Rend des captures (dossier SNAPSHOT_DIR) pour les regarder : la frise, Pépin, l'affiche.
@MainActor
@Suite("Captures")
struct SnapshotTests {
    func save<V: View>(_ v: V, _ name: String, _ size: CGSize, dark: Bool = false) throws {
        let content = v.frame(width: size.width, height: size.height)
            .environment(\.palette, Palette(dark ? .dark : .light))
            .environment(\.colorScheme, dark ? .dark : .light)
            .background(Palette(dark ? .dark : .light).bg)
        let r = ImageRenderer(content: content)
        r.scale = 2
        let img = try #require(r.cgImage)
        #expect(img.width == Int(size.width * 2))
        guard let dir = ProcessInfo.processInfo.environment["SNAPSHOT_DIR"] else { return }
        let url = URL(fileURLWithPath: dir).appendingPathComponent(name + ".png")
        let dest = try #require(CGImageDestinationCreateWithURL(url as CFURL, "public.png" as CFString, 1, nil))
        CGImageDestinationAddImage(dest, img, nil)
        #expect(CGImageDestinationFinalize(dest))
    }

    func timeline(_ vertical: Bool, _ vp: Viewport? = nil) -> some View {
        let f = Frise.sample()
        return FriseTimeline(frise: f, today: today, vertical: vertical, viewport: .constant(vp ?? .overview(f, today: today)), cross: .constant(0), selected: nil, onTap: { _, _ in })
    }

    @Test func captures() throws {
        try save(timeline(true), "1-portrait", CGSize(width: 390, height: 700))
        try save(timeline(true), "2-portrait-sombre", CGSize(width: 390, height: 700), dark: true)
        let zoom = Viewport(start: Double(Day(iso: "2014-06-01")!.serial), span: 365 * 7)
        try save(timeline(true, zoom), "3-portrait-zoom", CGSize(width: 390, height: 700))
        try save(timeline(false), "4-paysage", CGSize(width: 844, height: 340))
        try save(timeline(false, zoom), "5-paysage-zoom", CGSize(width: 844, height: 340))
        try save(HStack { ForEach([Face.smile, .happy, .neutral, .sad, .think, .wow], id: \.self) { PepinFace(face: $0, hue: 38, size: 80) } }, "6-pepin", CGSize(width: 520, height: 100))
        try save(PosterView(frise: Frise.sample(), today: today), "7-affiche", CGSize(width: 1080, height: 1350))
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("frise-root-\(UUID().uuidString)")
        let store = FriseStore(folder: dir, clock: { today.date() })
        try save(FriseRootView(store: store), "9-ecran-principal", CGSize(width: 390, height: 844))
        try save(PepinBubble(tip: Pepin.careTip(Moment(laneId: "", title: "", date: today)), onAction: { _ in }, onMood: { _ in }, onClose: {}).padding(), "8-filet", CGSize(width: 390, height: 260))
    }
}
