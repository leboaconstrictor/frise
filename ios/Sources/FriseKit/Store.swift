import Foundation
import Observation

/// La frise de l'utilisateur, sur l'appareil.
/// - écriture atomique (jamais de fichier à moitié écrit) ;
/// - une copie de secours par jour, les 14 derniers jours ;
/// - au chargement, si le fichier principal est abîmé, on repart de la copie la plus récente ;
/// - « Annuler » sur 80 étapes, une rafale de frappes comptant pour une seule.
@MainActor
@Observable
public final class FriseStore {
    public private(set) var frise: Frise
    public var pepin: PepinState { didSet { writePepin() } }
    /// Dernière erreur d'écriture (disque plein…), pour que l'interface puisse prévenir.
    public private(set) var saveError: String?

    @ObservationIgnored let folder: URL
    @ObservationIgnored let clock: () -> Date
    @ObservationIgnored private var undoStack: [Frise] = []
    @ObservationIgnored private var lastPush = Date.distantPast

    public var today: Day { Day.today(clock()) }
    public var canUndo: Bool { !undoStack.isEmpty }

    var mainURL: URL { folder.appendingPathComponent("frise.json") }
    var pepinURL: URL { folder.appendingPathComponent("pepin.json") }
    var backupFolder: URL { folder.appendingPathComponent("Copies de secours", isDirectory: true) }

    public init(folder: URL? = nil, clock: @escaping () -> Date = Date.init) {
        let dir = folder ?? FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0].appendingPathComponent("Frise", isDirectory: true)
        self.folder = dir
        self.clock = clock
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let main = dir.appendingPathComponent("frise.json")
        self.frise = (try? Data(contentsOf: main)).flatMap(Frise.load) ?? FriseStore.latestBackup(in: dir.appendingPathComponent("Copies de secours")) ?? .sample()
        self.pepin = (try? Data(contentsOf: dir.appendingPathComponent("pepin.json"))).flatMap { try? JSONDecoder().decode(PepinState.self, from: $0) } ?? PepinState()
    }

    /// Toute modification passe par ici. `force` : étape d'annulation distincte même si rapprochée.
    public func update(force: Bool = false, _ change: (inout Frise) -> Void) {
        var next = frise
        change(&next)
        guard next != frise else { return }
        let now = clock()
        if force || now.timeIntervalSince(lastPush) > 0.9 || undoStack.isEmpty {
            undoStack.append(frise)
            if undoStack.count > 80 { undoStack.removeFirst() }
        }
        lastPush = now
        frise = next
        write()
    }

    @discardableResult
    public func undo() -> Bool {
        guard let prev = undoStack.popLast() else { return false }
        frise = prev
        lastPush = .distantPast
        write()
        return true
    }

    /// Remplace la frise par un fichier importé (export web ou iOS). Refuse ce qui n'est pas une frise.
    @discardableResult
    public func importData(_ data: Data) -> Bool {
        guard var f = Frise.load(data) else { return false }
        f.sample = nil
        update(force: true) { $0 = f }
        return true
    }

    public func replace(with f: Frise) { update(force: true) { $0 = f } }

    public func markExported() { pepin.exportAt = today }

    // MARK: Écriture

    private func write() {
        let data = frise.jsonData()
        do {
            try data.write(to: mainURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            saveError = nil
            if !frise.isSample { try backup(data) }
        } catch {
            saveError = "Je n’arrive plus à enregistrer sur cet appareil. Exporte ta frise pour ne rien perdre."
        }
    }

    private func backup(_ data: Data) throws {
        let fm = FileManager.default
        try fm.createDirectory(at: backupFolder, withIntermediateDirectories: true)
        try data.write(to: backupFolder.appendingPathComponent("frise-\(today.iso).json"), options: .atomic)
        let all = (try? fm.contentsOfDirectory(atPath: backupFolder.path))?.filter { $0.hasPrefix("frise-") }.sorted() ?? []
        for old in all.dropLast(14) { try? fm.removeItem(at: backupFolder.appendingPathComponent(old)) }
    }

    static func latestBackup(in dir: URL) -> Frise? {
        let names = (try? FileManager.default.contentsOfDirectory(atPath: dir.path))?.filter { $0.hasPrefix("frise-") }.sorted(by: >) ?? []
        for n in names { if let f = (try? Data(contentsOf: dir.appendingPathComponent(n))).flatMap(Frise.load) { return f } }
        return nil
    }

    private func writePepin() {
        if let d = try? JSONEncoder().encode(pepin) { try? d.write(to: pepinURL, options: .atomic) }
    }

    // MARK: Pépin

    public var tips: [Tip] { Pepin.tips(frise, today: today, state: pepin) }
    public func dismiss(_ tip: Tip) { pepin.dismiss(tip.id, today: today) }

    /// Enregistre un bilan du mois. Renvoie le conseil du filet de sécurité s'il doit s'afficher.
    @discardableResult
    public func checkin(_ mood: Mood, year: Int, month: Int) -> Tip? {
        let t = today
        update(force: true) { $0.checkin(mood, year: year, month: month, today: t) }
        pepin.checkin = String(format: "%04d-%02d", year, month)
        if let c = Pepin.careNeeded(frise, today: t) {
            let tip = Pepin.careTip(c)
            if !pepin.isDismissed(tip.id, today: t) { return tip }
        }
        return nil
    }
}
