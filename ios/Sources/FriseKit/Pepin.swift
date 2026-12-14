import Foundation

/// Pépin, la mascotte : un moteur de conseils sans interface, entièrement testable.
public enum Face: String, Sendable { case smile, happy, neutral, sad, think, wow }

/// Ce que fait un bouton de Pépin. L'interface décide comment l'exécuter.
public enum PepinAction: Hashable, Sendable {
    case dismiss
    case startGuide
    case addEra
    case addMoment
    case addMomentOn(Day, title: String, focusNote: Bool)
    case addArcBetween(Day, Day)
    case editNote(ItemRef)
    case reveal(ItemRef)
    case call3114
    case openHelp
    case export
    case read
    case poster
}

public struct TipButton: Hashable, Sendable {
    public let label: String
    public let action: PepinAction
    public init(_ label: String, _ action: PepinAction) { self.label = label; self.action = action }
}

/// Question d'humeur posée par Pépin : bilan du mois, ou humeur d'une ère.
public enum MoodQuestion: Hashable, Sendable {
    case checkin(year: Int, month: Int)
    case era(String)
}

public struct Tip: Identifiable, Hashable, Sendable {
    public let id: String
    public let priority: Int
    public let face: Face
    public let text: String
    public var buttons: [TipButton] = []
    public var moodQuestion: MoodQuestion? = nil
    /// Catégorie sans identifiant personnel (pour les statistiques : jamais de contenu).
    public init(id: String, priority: Int, face: Face, text: String, buttons: [TipButton] = [], moodQuestion: MoodQuestion? = nil) {
        self.id = id; self.priority = priority; self.face = face; self.text = text; self.buttons = buttons; self.moodQuestion = moodQuestion
    }
    public var kind: String { String(id.replacingOccurrences(of: "once:", with: "").split(separator: ":").first ?? "") }
}

/// Ce dont Pépin se souvient (conseils fermés, dernier bilan…). Jamais le contenu de la frise.
public struct PepinState: Codable, Hashable, Sendable {
    public var dismissed: [String: Day] = [:]
    public var checkin: String = ""
    public var exportAt: Day? = nil
    public var lastAuto: Day? = nil
    public init() {}

    /// Un conseil fermé revient au bout de 7 jours ; ceux qui ne doivent pas se répéter, jamais.
    public func isDismissed(_ id: String, today: Day) -> Bool {
        guard let d = dismissed[id] else { return false }
        if ["once:", "care:", "bday:", "newyear:", "start:"].contains(where: id.hasPrefix) { return true }
        return today.serial - d.serial < 7
    }
    public mutating func dismiss(_ id: String, today: Day) { dismissed[id] = today }
}

public enum Pepin {
    public static let helpURL = URL(string: "https://www.sante.fr/prevention-du-suicide-quels-sont-les-dispositifs-daide-et-decoute")!

    public static let cheers = [
        "Tout est enregistré. Je veille sur ta frise !",
        "Chaque souvenir ajouté rend ta frise plus belle.",
        "Reviens me voir quand tu veux, je ne bouge pas d’ici.",
        "Tu savais ? Tu peux relire ta vie comme un livre avec le bouton Relire.",
    ]

    /// Tous les conseils utiles aujourd'hui, du plus important au moins important.
    public static func tips(_ f: Frise, today: Day, state: PepinState) -> [Tip] {
        var t: [Tip] = []
        if f.isSample {
            t.append(Tip(id: "once:hello", priority: 100, face: .happy,
                         text: "Coucou, moi c’est Pépin ! Ici, c’est une frise d’exemple. On dessine la tienne ? Deux minutes suffisent.",
                         buttons: [TipButton("Créer ma frise", .startGuide), TipButton("Explorer d’abord", .dismiss)]))
        } else if let c = careNeeded(f, today: today) {
            t.append(careTip(c))
        }
        if let o = onThisDay(f, today: today) {
            let near = o.delta > 0 ? " (à \(plural(o.delta, "jour")) près)" : ""
            t.append(Tip(id: "otd:\(today.iso)", priority: 90, face: .wow,
                         text: "Ce jour-là, il y a \(plural(o.yearsAgo, "an"))\(near) : \(o.title.isEmpty ? "un moment sans titre" : o.title).",
                         buttons: [TipButton("Revoir ce moment", .reveal(o.ref))]))
        }
        if !f.isSample {
            t += landmarkTips(f, today: today)
            if f.eras.isEmpty {
                t.append(Tip(id: "noera", priority: 85, face: .smile, text: "Commence par découper ta vie en grands chapitres : l’enfance, les études, une ville, un amour…",
                             buttons: [TipButton("Ajouter une ère", .addEra)]))
            }
            if let mm = monthToReview(today), state.checkin != String(format: "%04d-%02d", mm.year, mm.month) {
                t.append(Tip(id: "checkin:\(mm.year)-\(mm.month)", priority: 80, face: .smile,
                             text: "Alors, comment s’est passé \(monthNames[mm.month - 1]) ?", moodQuestion: .checkin(year: mm.year, month: mm.month)))
            }
            if f.itemCount >= 6, today.serial - (state.exportAt?.serial ?? Int.min / 2) > 30 {
                t.append(Tip(id: "export", priority: 70, face: .smile,
                             text: state.exportAt == nil ? "Ta frise n’existe que sur cet appareil. Fais-en une sauvegarde, au cas où."
                                                         : "Ça fait un mois depuis ta dernière sauvegarde. Un petit export pour être tranquille ?",
                             buttons: [TipButton("Sauvegarder", .export)]))
            }
            if let e = f.sortedEras.first(where: { $0.mood == nil }) {
                t.append(Tip(id: "mood:\(e.id)", priority: 50, face: .think, text: "Comment as-tu vécu « \(e.title.isEmpty ? "cette ère" : e.title) » ?", moodQuestion: .era(e.id)))
            }
            if let g = f.findGap(today: today) {
                t.append(Tip(id: "gap:\(g.from.year)", priority: 45, face: .think,
                             text: "Je ne vois rien entre \(g.from.year) et \(g.to.year). Que s’est-il passé à ce moment-là ?",
                             buttons: [TipButton("Ajouter un arc", .addArcBetween(g.from, g.to)), TipButton("Plus tard", .dismiss)]))
            }
            if let e = f.sortedEras.first(where: { $0.note.isEmpty }) {
                t.append(Tip(id: "note:\(e.id)", priority: 40, face: .smile, text: "Tu n’as encore rien écrit sur « \(e.title.isEmpty ? "cette ère" : e.title) ». Une phrase suffit.",
                             buttons: [TipButton("Écrire", .editNote(.era(e.id)))]))
            }
            if f.events.count < 5 {
                t.append(Tip(id: "moments", priority: 30, face: .happy, text: "Ajoute un moment marquant : une rencontre, un départ, une victoire… Ce sont eux qui font vibrer ta frise.",
                             buttons: [TipButton("Ajouter un moment", .addMoment)]))
            }
            if f.eras.filter({ !$0.note.isEmpty }).count >= 2 {
                t.append(Tip(id: "read", priority: 20, face: .happy, text: "Envie de relire ta vie comme un livre, chapitre par chapitre ?", buttons: [TipButton("Relire", .read)]))
            }
            if f.eras.count >= 3 {
                t.append(Tip(id: "poster", priority: 15, face: .wow, text: "Ta frise est jolie ! Tu veux en faire une image à garder ou à partager ?", buttons: [TipButton("Créer l’image", .poster)]))
            }
        }
        t.append(Tip(id: "gestures", priority: 5, face: .smile, text: "Astuce : pince pour zoomer, glisse pour voyager dans le temps, touche une ère pour y entrer.",
                     buttons: [TipButton("Merci !", .dismiss)]))
        return t.filter { !state.isDismissed($0.id, today: today) }.sorted { $0.priority > $1.priority }
    }

    /// Au lancement : un seul conseil spontané par jour, et seulement s'il est vraiment utile.
    public static func spontaneous(_ f: Frise, today: Day, state: PepinState) -> Tip? {
        guard state.lastAuto != today, let first = tips(f, today: today, state: state).first, first.priority >= 40 else { return nil }
        return first
    }

    // MARK: Filet de sécurité
    // Si les 3 humeurs les plus récentes sont toutes « Très dur » et que la dernière date de moins de
    // 90 jours, Pépin dit avec douceur qu'on peut en parler. Des souvenirs durs anciens ne comptent pas.

    public static func careNeeded(_ f: Frise, today: Day) -> Moment? {
        let moods = f.events.filter { $0.mood != nil }.sorted { $0.date < $1.date }
        let last3 = moods.suffix(3)
        guard last3.count == 3, last3.allSatisfy({ $0.mood == .veryHard }), let last = last3.last,
              today.serial - last.date.serial <= 90 else { return nil }
        return last
    }

    public static func careTip(_ last: Moment) -> Tip {
        Tip(id: "care:\(last.id)", priority: 99, face: .neutral,
            text: "Tu as noté plusieurs moments très durs ces derniers temps. Tu n’as pas à porter ça seul·e : en parler à quelqu’un peut aider. Le 3114 est gratuit et répond jour et nuit, pour toi ou pour un proche. En cas d’urgence : le 15 ou le 112.",
            buttons: [TipButton("Appeler le 3114", .call3114), TipButton("Autres aides", .openHelp), TipButton("Merci", .dismiss)])
    }

    // MARK: Repères temporels (effet « nouveau départ » ; souvenirs concentrés aux débuts de chapitres)

    public static func landmarkTips(_ f: Frise, today: Day) -> [Tip] {
        var t: [Tip] = []
        if let bday = f.birth.sameDay(inYear: today.year) {
            let since = today.serial - bday.serial
            if (0...3).contains(since) {
                let age = Day.years(from: f.birth, to: today)
                t.append(Tip(id: "bday:\(today.year)", priority: 92, face: .happy,
                             text: "Joyeux anniversaire ! 🎂 \(age) ans\(since > 0 ? " depuis quelques jours" : " aujourd’hui"). Qu’est-ce qui a marqué ton année passée ?",
                             buttons: [TipButton("L’écrire", .addMomentOn(today, title: "Mes \(age) ans", focusNote: true)), TipButton("Plus tard", .dismiss)]))
            }
        }
        if today.month == 1, today.day <= 7 {
            let y = today.year - 1
            t.append(Tip(id: "newyear:\(today.year)", priority: 88, face: .wow,
                         text: "Bonne année ! Si \(y) était un chapitre de ta vie, quel titre lui donnerais-tu ?",
                         buttons: [TipButton("Lui donner un titre", .addMomentOn(Day(y: y, m: 12, d: 31)!, title: "\(y) : ", focusNote: false)), TipButton("Plus tard", .dismiss)]))
        }
        let bare = f.sortedEras.first { e in
            e.start > f.birth.adding(years: 1) && !f.events.contains { v in
                v.date.serial >= e.start.serial - 60 && v.date.serial <= e.start.serial + 182
            }
        }
        if let e = bare {
            t.append(Tip(id: "start:\(e.id)", priority: 42, face: .think,
                         text: "Qu’est-ce qui a marqué le début de « \(e.title.isEmpty ? "cette ère" : e.title) » ? Les débuts de chapitres sont souvent les souvenirs les plus nets.",
                         buttons: [TipButton("Ajouter ce souvenir", .addMomentOn(e.start, title: "", focusNote: false)), TipButton("Plus tard", .dismiss)]))
        }
        return t
    }

    // MARK: Il y a X ans aujourd'hui

    public struct OnThisDay: Hashable, Sendable { public let ref: ItemRef; public let title: String; public let yearsAgo: Int; public let delta: Int }

    public static func onThisDay(_ f: Frise, today: Day) -> OnThisDay? {
        var c: [(o: OnThisDay, isEvent: Bool)] = []
        func add(_ d: Day, _ title: String, _ ref: ItemRef, _ isEvent: Bool) {
            let ago = today.year - d.year
            guard ago >= 1 else { return }
            let best = [today.year - 1, today.year, today.year + 1].compactMap { d.sameDay(inYear: $0) }.map { abs($0.serial - today.serial) }.min() ?? .max
            if best <= 7 { c.append((OnThisDay(ref: ref, title: title, yearsAgo: ago, delta: best), isEvent)) }
        }
        f.events.forEach { add($0.date, $0.title, .moment($0.id), true) }
        f.arcs.forEach { add($0.start, "Début de « \($0.title) »", .arc($0.id), false) }
        f.eras.forEach { add($0.start, "Début de l’ère « \($0.title) »", .era($0.id), false) }
        return c.min { a, b in a.o.delta != b.o.delta ? a.o.delta < b.o.delta : (a.isEvent && !b.isEvent) }?.o
    }

    /// Le mois à faire en bilan : du 24 au dernier jour, le mois en cours ; du 1er au 6, le précédent.
    public static func monthToReview(_ today: Day) -> (year: Int, month: Int)? {
        if today.day >= 24 { return (today.year, today.month) }
        if today.day <= 6 { let p = today.startOfMonth.adding(days: -1); return (p.year, p.month) }
        return nil
    }
}
