import SwiftUI
import UniformTypeIdentifiers
import FriseKit

/// L'écran principal de Frise.
public struct FriseRootView: View {
    @Bindable var store: FriseStore
    public init(store: FriseStore) { self.store = store }

    @AppStorage("frise.orient") private var orient = "auto"
    @State private var viewport: Viewport?
    @State private var cross: CGFloat = 0
    @State private var selected: ItemRef?
    @State private var editing: Editing?
    @State private var tip: Tip?
    @State private var toast: Toast?
    @State private var showGuide = false
    @State private var showReader = false
    @State private var showPoster = false
    @State private var showMenu = false
    @State private var exporting = false
    @State private var importing = false
    @State private var confirmGuide = false
    @Environment(\.openURL) private var openURL
    @Environment(\.colorScheme) private var scheme

    struct Editing: Identifiable { let ref: ItemRef; var focusNote = false; var id: String { ref.id } }
    struct Toast: Equatable { let text: String; var undo = false; let id = UUID() }

    var pal: Palette { Palette(scheme) }
    var frise: Frise { store.frise }
    var today: Day { store.today }

    public var body: some View {
        GeometryReader { geo in
            let vertical = orient == "v" || (orient == "auto" && geo.size.height > geo.size.width)
            let vp = viewport ?? .overview(frise, today: today)
            VStack(spacing: 0) {
                header(vp, vertical: vertical, size: geo.size)
                if vertical { laneLegend }
                FriseTimeline(frise: frise, today: today, vertical: vertical,
                              viewport: Binding(get: { viewport ?? vp }, set: { viewport = $0 }),
                              cross: $cross, selected: selected, onTap: { ref, _ in tap(ref, vp: vp) })
                    .padding(.bottom, 74)   // la barre du bas ne cache pas aujourd'hui
            }
            .overlay(alignment: .bottom) { bottomBar(vertical: vertical) }
            .overlay(alignment: .top) { toastView }
            .onChange(of: vertical) { cross = 0 }
        }
        .background(pal.bg.ignoresSafeArea())
        .environment(\.palette, pal)
        .environment(\.locale, Locale(identifier: "fr_FR"))
        .sheet(item: $editing, onDismiss: { selected = nil }) { e in
            EditorView(store: store, ref: e.ref, focusNote: e.focusNote,
                       onDelete: { say($0, undo: true) },
                       onZoom: { reveal($0, edit: false) })
                .environment(\.palette, pal)
                .presentationDetents([.medium, .large])
                .presentationBackgroundInteraction(.enabled(upThrough: .medium))
        }
        .fullScreen(isPresented: $showGuide) {
            GuideView(today: today, onFinish: { f in
                store.replace(with: f); viewport = nil; cross = 0; showGuide = false
                showTip(Tip(id: "say", priority: 0, face: .happy, text: "Et voilà ta frise ! Touche un chapitre pour l’ouvrir, pince pour zoomer. Je reste là si tu as besoin.", buttons: [TipButton("Merci Pépin", .dismiss)]))
            }, onClose: { showGuide = false })
            .withPalette()
        }
        .fullScreen(isPresented: $showReader) { ReaderView(frise: frise, today: today, onClose: { showReader = false }).withPalette() }
        .sheet(isPresented: $showPoster) { PosterSheet(frise: frise, today: today) }
        .sheet(isPresented: $showMenu) {
            MenuView(store: store, orient: $orient, perform: { a in showMenu = false; DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) { perform(a) } },
                     showPromise: { showMenu = false; showTip(Tip(id: "say", priority: 0, face: .happy, text: "Ma promesse : " + promesse.map { "\($0.title.lowercased()) (\($0.detail))" }.joined(separator: " ; ") + ".", buttons: [TipButton("Merci", .dismiss)])) },
                     startGuide: { showMenu = false; askGuide() },
                     importFile: { showMenu = false; importing = true })
                .withPalette()
        }
        .fileExporter(isPresented: $exporting, document: FriseDocument(frise: frise), contentType: .json, defaultFilename: "ma-frise-\(today.iso)") { r in
            if case .success = r { store.markExported(); say("Sauvegarde enregistrée") }
        }
        .fileImporter(isPresented: $importing, allowedContentTypes: [.json, .plainText, .data]) { r in importFile(r) }
        .confirmationDialog("Créer une nouvelle frise remplacera celle-ci. Pense à l’exporter avant si tu veux la garder.", isPresented: $confirmGuide, titleVisibility: .visible) {
            Button("Exporter d’abord") { exporting = true }
            Button("Remplacer ma frise", role: .destructive) { showGuide = true }
        }
        .task {
            try? await Task.sleep(for: .milliseconds(1300))
            if tip == nil, let t = Pepin.spontaneous(frise, today: today, state: store.pepin) {
                store.pepin.lastAuto = today
                showTip(t)
            }
        }
        .onChange(of: store.saveError) { _, e in
            if let e { showTip(Tip(id: "say", priority: 0, face: .sad, text: e, buttons: [TipButton("Exporter", .export)])) }
        }
    }

    // MARK: En-tête

    func header(_ vp: Viewport, vertical: Bool, size: CGSize) -> some View {
        let center = Day(serial: Int(vp.start + vp.span / 2))
        let era = frise.era(at: center, today: today)
        return HStack(alignment: .firstTextBaseline) {
            VStack(alignment: .leading, spacing: 2) {
                Text("Ma vie").font(.largeTitle.bold()).foregroundStyle(pal.ink)
                Group {
                    if let era, vp.span < Double(today.serial - frise.birth.serial) * 0.8 { Text(era.title.isEmpty ? "Sans titre" : era.title) }
                    else { Text("\(frise.birth.year) – aujourd’hui") }
                }
                .font(.subheadline.weight(.medium)).foregroundStyle(pal.muted)
                .contentTransition(.opacity)
                if frise.isSample {
                    Button("Frise d’exemple · Créer la mienne →") { askGuide() }
                        .font(.caption.weight(.semibold)).buttonStyle(.plain).foregroundStyle(pal.accent).padding(.top, 2)
                }
            }
            Spacer()
            Text(spanLabel(vp.span)).font(.footnote.monospacedDigit()).foregroundStyle(pal.muted)
                .accessibilityLabel("Zoom : \(spanLabel(vp.span))")
            Button { showMenu = true } label: {
                Image(systemName: "ellipsis").font(.body.weight(.bold)).foregroundStyle(pal.ink)
                    .frame(width: 40, height: 40).background(Circle().fill(pal.hairline))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Menu")
        }
        .padding(.horizontal, 20).padding(.top, 6).padding(.bottom, 8)
    }

    func spanLabel(_ span: Double) -> String {
        let y = span / 365.25
        if y >= 1.5 { return "\(Int(y.rounded())) ans visibles" }
        let m = max(1, Int((span / 30.4).rounded()))
        return "\(m) mois visibles"
    }

    var laneLegend: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(frise.lanes) { l in
                    Button { editing = Editing(ref: .lane(l.id)) } label: {
                        HStack(spacing: 6) {
                            Circle().fill(pal.lane(l.hue)).frame(width: 8, height: 8)
                            Text(l.name.isEmpty ? "Sans nom" : l.name).font(.caption.weight(.medium)).foregroundStyle(pal.ink)
                        }
                        .padding(.horizontal, 10).padding(.vertical, 6)
                        .background(Capsule().fill(pal.hairline.opacity(0.7)))
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Piste \(l.name)")
                    .accessibilityHint("Touche deux fois pour la renommer ou la supprimer.")
                }
            }
            .padding(.horizontal, 20).padding(.vertical, 6)
        }
    }

    // MARK: Barre du bas et Pépin

    func bottomBar(vertical: Bool) -> some View {
        VStack(alignment: .trailing, spacing: 10) {
            if let tip {
                PepinBubble(tip: tip, onAction: { b in tap(button: b, of: tip) }, onMood: { m in mood(m, for: tip) },
                            onClose: { store.dismiss(tip); withAnimation(.snappy) { self.tip = nil } })
                    .transition(.scale(scale: 0.85, anchor: .bottomTrailing).combined(with: .opacity))
                    .frame(maxWidth: 440)
            }
            HStack(alignment: .bottom) {
                dock(vertical: vertical)
                Spacer()
                Button { pepinTapped() } label: {
                    PepinFace(face: tip?.face ?? .smile, hue: pepinHue, size: 60)
                        .overlay(alignment: .topTrailing) {
                            if tip == nil && store.tips.contains(where: { $0.priority >= 40 }) {
                                Circle().fill(.red).frame(width: 11, height: 11).overlay(Circle().stroke(pal.bg, lineWidth: 2)).offset(x: -6, y: 6)
                            }
                        }
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Pépin")
                .accessibilityHint("Touche deux fois pour un conseil.")
            }
        }
        .padding(.horizontal, 16).padding(.bottom, 8)
    }

    var pepinHue: Double {
        guard let vp = viewport else { return 38 }
        return frise.era(at: Day(serial: Int(vp.start + vp.span / 2)), today: today)?.hue ?? 38
    }

    func dock(vertical: Bool) -> some View {
        HStack(spacing: 2) {
            dockButton("minus.magnifyingglass", "Dézoomer") { zoomBy(0.5) }
            dockButton("plus.magnifyingglass", "Zoomer") { zoomBy(2) }
            dockButton("arrow.up.left.and.arrow.down.right", "Vue d’ensemble") { withAnimation(.snappy) { viewport = nil; cross = 0 } }
            dockButton(vertical ? "rectangle.split.3x1" : "rectangle.split.1x2", vertical ? "Mettre la frise à l’horizontale" : "Mettre la frise à la verticale") {
                withAnimation(.snappy) { orient = vertical ? "h" : "v" }
            }
            dockButton("book", "Relire") { showReader = true }
            Menu {
                Button { create(.era) } label: { Label("Une ère", systemImage: "rectangle.fill") }
                Button { create(.arc) } label: { Label("Un arc", systemImage: "capsule.fill") }
                Button { create(.moment) } label: { Label("Un moment", systemImage: "circle.fill") }
                Button { create(.lane) } label: { Label("Une piste", systemImage: "line.3.horizontal") }
            } label: {
                Image(systemName: "plus").font(.title3.weight(.bold)).foregroundStyle(.white)
                    .frame(width: 46, height: 46).background(Circle().fill(pal.accent))
            }
            .accessibilityLabel("Ajouter")
        }
        .padding(5)
        .background(.regularMaterial, in: Capsule())
        .shadow(color: .black.opacity(0.1), radius: 14, y: 6)
    }

    func dockButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.body.weight(.semibold)).foregroundStyle(pal.ink).frame(width: 42, height: 46)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    @ViewBuilder var toastView: some View {
        if let toast {
            HStack(spacing: 14) {
                Text(toast.text).font(.subheadline.weight(.medium))
                if toast.undo {
                    Button("Annuler") { if store.undo() { say("Modification annulée") } }.font(.subheadline.bold())
                }
            }
            .padding(.horizontal, 18).padding(.vertical, 12)
            .background(.thickMaterial, in: Capsule())
            .shadow(color: .black.opacity(0.12), radius: 12, y: 4)
            .padding(.top, 8)
            .transition(.move(edge: .top).combined(with: .opacity))
            .task(id: toast.id) {
                try? await Task.sleep(for: .seconds(4))
                withAnimation { if self.toast?.id == toast.id { self.toast = nil } }
            }
            .accessibilityAddTraits(.isStaticText)
            .onAppear { AccessibilityNotification.Announcement(toast.text).post() }
        }
    }

    // MARK: Actions

    func say(_ text: String, undo: Bool = false) { withAnimation(.snappy) { toast = Toast(text: text, undo: undo) } }
    func showTip(_ t: Tip) { withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { tip = t } }

    func askGuide() { if frise.isSample { showGuide = true } else { confirmGuide = true } }

    func pepinTapped() {
        Haptics.tap()
        if tip != nil { withAnimation(.snappy) { tip = nil }; return }
        if let t = store.tips.first, t.id != "gestures" { showTip(t) }
        else { showTip(Tip(id: "say", priority: 0, face: .happy, text: Pepin.cheers.randomElement()!, buttons: [TipButton("Merci Pépin", .dismiss)])) }
    }

    func tap(button b: TipButton, of t: Tip) {
        if t.id != "say" { store.dismiss(t) }
        withAnimation(.snappy) { tip = nil }
        perform(b.action)
    }

    func mood(_ m: Mood, for t: Tip) {
        store.dismiss(t)
        switch t.moodQuestion {
        case .checkin(let y, let mo)?:
            if let care = store.checkin(m, year: y, month: mo) { showTip(care); return }
            showTip(Tip(id: "say", priority: 0, face: m.rawValue >= 1 ? .happy : m.rawValue <= -1 ? .sad : .smile,
                        text: m.rawValue >= 1 ? "Super ! C’est noté, ta courbe d’humeur monte." : m.rawValue <= -1 ? "Merci de me le dire. C’est noté, ça compte aussi." : "C’est noté !",
                        buttons: [TipButton("Ajouter un mot", .editNote(.moment(store.frise.events.last!.id))), TipButton("Plus tard", .dismiss)]))
        case .era(let id)?:
            store.update(force: true) { f in if let i = f.eras.firstIndex(where: { $0.id == id }) { f.eras[i].mood = m } }
            showTip(Tip(id: "say", priority: 0, face: .happy, text: "Merci ! Ta courbe d’humeur prend forme.", buttons: [TipButton("OK", .dismiss)]))
        case nil: withAnimation { tip = nil }
        }
    }

    func perform(_ a: PepinAction) {
        switch a {
        case .dismiss: break
        case .startGuide: askGuide()
        case .addEra: create(.era)
        case .addMoment: create(.moment)
        case .addMomentOn(let d, let title, let focusNote):
            var id = ""
            store.update(force: true) { id = $0.addMoment(d, title: title).id }
            reveal(.moment(id), edit: true, focusNote: focusNote)
        case .addArcBetween(let a, let b):
            var id = ""
            store.update(force: true) { f in var arc = f.newArc(at: a, today: today); arc.end = b; id = arc.id; f.arcs[f.arcs.count - 1] = arc }
            reveal(.arc(id), edit: true)
        case .editNote(let r): reveal(r, edit: true, focusNote: true)
        case .reveal(let r): reveal(r, edit: true)
        case .call3114: openURL(URL(string: "tel:3114")!)
        case .openHelp: openURL(Pepin.helpURL)
        case .export: exporting = true
        case .read: showReader = true
        case .poster: showPoster = true
        }
    }

    enum NewKind { case era, arc, moment, lane }
    func create(_ k: NewKind) {
        let vp = viewport ?? .overview(frise, today: today)
        let center = Day(serial: min(max(Int(vp.start + vp.span / 2), frise.birth.serial), today.serial))
        var ref: ItemRef = .era("")
        store.update(force: true) { f in
            switch k {
            case .era: ref = .era(f.newEra(at: center, today: today).id)
            case .arc: ref = .arc(f.newArc(at: center, today: today).id)
            case .moment: ref = .moment(f.addMoment(center).id)
            case .lane: ref = .lane(f.newLane().id)
            }
        }
        selected = ref
        editing = Editing(ref: ref)
    }

    func tap(_ ref: ItemRef?, vp: Viewport) {
        guard let ref else { selected = nil; return }
        Haptics.tap()
        if case .era(let id) = ref, let e = frise.eras.first(where: { $0.id == id }) {
            let len = Double(e.end(or: today).serial - e.start.serial)
            if len < vp.span * 0.7 {     // toucher une ère : on y entre
                withAnimation(.snappy(duration: 0.5)) { viewport = .fit(Double(e.start.serial), Double(e.end(or: today).serial)) }
                selected = ref
                return
            }
        }
        selected = ref
        editing = Editing(ref: ref)
    }

    func reveal(_ ref: ItemRef, edit: Bool, focusNote: Bool = false) {
        let range: (Int, Int)? = {
            switch ref {
            case .era(let i): return frise.eras.first { $0.id == i }.map { ($0.start.serial, $0.end(or: today).serial) }
            case .arc(let i): return frise.arcs.first { $0.id == i }.map { ($0.start.serial, $0.end(or: today).serial) }
            case .moment(let i): return frise.events.first { $0.id == i }.map { ($0.date.serial - 400, $0.date.serial + 400) }
            case .lane: return nil
            }
        }()
        if let (a, b) = range {
            let pad = max(Double(b - a) * 0.3, 180)
            withAnimation(.snappy(duration: 0.5)) { viewport = .fit(Double(a) - pad, Double(b) + pad) }
        }
        selected = ref
        if edit { editing = Editing(ref: ref, focusNote: focusNote) }
    }

    func zoomBy(_ k: Double) {
        withAnimation(.snappy) {
            var vp = viewport ?? .overview(frise, today: today)
            let mid = vp.start + vp.span / 2
            vp.span = min(max(vp.span / k, Viewport.minSpan), max(Double(today.serial - frise.birth.serial) * 1.25, 3650))
            vp.start = mid - vp.span / 2
            viewport = vp
        }
    }

    func importFile(_ r: Result<URL, Error>) {
        guard case .success(let url) = r else { return }
        let ok = url.startAccessingSecurityScopedResource()
        defer { if ok { url.stopAccessingSecurityScopedResource() } }
        if let data = try? Data(contentsOf: url), store.importData(data) {
            viewport = nil; cross = 0
            say("Frise importée", undo: true)
        } else {
            showTip(Tip(id: "say", priority: 0, face: .sad, text: "Ce fichier ne ressemble pas à une frise exportée. Rien n’a été changé.", buttons: [TipButton("OK", .dismiss)]))
        }
    }
}

/// Le fichier d'export : le même JSON que la version web.
struct FriseDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.json] }
    let frise: Frise
    init(frise: Frise) { self.frise = frise }
    init(configuration: ReadConfiguration) throws {
        guard let d = configuration.file.regularFileContents, let f = Frise.load(d) else { throw CocoaError(.fileReadCorruptFile) }
        frise = f
    }
    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper { FileWrapper(regularFileWithContents: frise.exportData()) }
}
