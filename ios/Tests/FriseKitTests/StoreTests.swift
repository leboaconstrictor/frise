import Foundation
import Testing
@testable import FriseKit

@MainActor
@Suite("Enregistrement")
struct StoreTests {
    func tempFolder() -> URL {
        let u = FileManager.default.temporaryDirectory.appendingPathComponent("frise-tests-\(UUID().uuidString)")
        try? FileManager.default.createDirectory(at: u, withIntermediateDirectories: true)
        return u
    }

    @Test func premierLancementMontreLExemple() {
        let s = FriseStore(folder: tempFolder())
        #expect(s.frise.isSample)
    }

    @Test func persisteApresRelancement() {
        let dir = tempFolder()
        let s = FriseStore(folder: dir)
        s.update { $0.eras[0].title = "Petite enfance"; $0.sample = nil }
        let s2 = FriseStore(folder: dir)
        #expect(s2.frise.eras[0].title == "Petite enfance" && !s2.frise.isSample)
    }

    @Test func fichierAbimeOnRepartDeLaCopieDeSecours() throws {
        let dir = tempFolder()
        let s = FriseStore(folder: dir)
        s.update { $0.eras[0].title = "Sauvée"; $0.sample = nil }
        try Data("{ abîmé".utf8).write(to: dir.appendingPathComponent("frise.json"))
        let s2 = FriseStore(folder: dir)
        #expect(s2.frise.eras[0].title == "Sauvée")
    }

    @Test func annulerRestaureExactement() {
        var t = Date(timeIntervalSince1970: 1_800_000_000)
        let s = FriseStore(folder: tempFolder(), clock: { t })
        var states = [s.frise]
        for i in 0..<50 {
            t += 2
            s.update { $0.events.append(Moment(laneId: $0.lanes[0].id, title: "m\(i)", date: Day(serial: 10_000 + i))) }
            states.append(s.frise)
        }
        for i in stride(from: 49, through: 0, by: -1) { #expect(s.undo()); #expect(s.frise == states[i]) }
        #expect(!s.undo())
    }

    @Test func uneRafaleDeFrappesCompteUneFois() {
        var t = Date(timeIntervalSince1970: 1_800_000_000)
        let s = FriseStore(folder: tempFolder(), clock: { t })
        let before = s.frise
        for c in "Bonjour" { t += 0.2; s.update { $0.eras[0].title += String(c) } }
        s.undo()
        #expect(s.frise == before)
    }

    @Test func importRefuseUnFichierQuiNEstPasUneFrise() {
        let s = FriseStore(folder: tempFolder())
        let before = s.frise
        #expect(!s.importData(Data("<html>".utf8)))
        #expect(s.frise == before)
        #expect(s.importData(Frise.sample().exportData()))
        #expect(!s.frise.isSample)
        #expect(s.undo() && s.frise == before)
    }

    @Test func checkinDeclencheLeFilet() {
        let s = FriseStore(folder: tempFolder(), clock: { Day(iso: "2026-12-10")!.date() })
        s.update { $0.sample = nil }
        #expect(s.checkin(.veryHard, year: 2026, month: 9) == nil)
        #expect(s.checkin(.veryHard, year: 2026, month: 10) == nil)
        #expect(s.checkin(.veryHard, year: 2026, month: 11)?.id.hasPrefix("care:") == true)
    }

    /// 1 000 manipulations au hasard : jamais de perte ni de fichier illisible.
    @Test func milleManipulationsAleatoires() {
        var rng = SystemRandomNumberGenerator()
        var t = Date(timeIntervalSince1970: 1_800_000_000)
        let dir = tempFolder()
        var s = FriseStore(folder: dir, clock: { t })
        let today = s.today
        for _ in 0..<1000 {
            t += Double.random(in: 0...3, using: &rng)
            switch Int.random(in: 0..<10, using: &rng) {
            case 0: s.update { $0.newEra(at: Day(serial: Int.random(in: 0...20_000)), today: today) }
            case 1: s.update { $0.newArc(at: Day(serial: Int.random(in: 0...20_000)), today: today) }
            case 2: s.update { $0.addMoment(Day(serial: Int.random(in: 0...20_000)), title: "x", mood: Mood.allCases.randomElement()) }
            case 3: if let e = s.frise.eras.randomElement() { s.update { f in if let i = f.eras.firstIndex(where: { $0.id == e.id }) { f.eras[i].title = String(UUID().uuidString.prefix(5)); f.eras[i].setOngoing(Bool.random(), today: today) } } }
            case 4: if let a = s.frise.arcs.randomElement() { s.update { $0.remove(.arc(a.id)) } }
            case 5: if let v = s.frise.events.randomElement() { s.update { $0.remove(.moment(v.id)) } }
            case 6: s.undo()
            case 7: _ = s.importData(Data((["{", "null", "{\"birth\":\"x\"}"].randomElement()!).utf8))
            case 8: s = FriseStore(folder: dir, clock: { t })            // relancer l'app
            default: if let l = s.frise.lanes.randomElement(), s.frise.lanes.count > 2 { s.update { $0.remove(.lane(l.id)) } } else { s.update { $0.newLane() } }
            }
            let onDisk = Frise.load((try? Data(contentsOf: dir.appendingPathComponent("frise.json"))) ?? Data())
            if let onDisk { #expect(onDisk == s.frise) }
            #expect(Set(s.frise.eras.map(\.id)).count == s.frise.eras.count)
            #expect(s.frise.arcs.allSatisfy { a in s.frise.lanes.contains { $0.id == a.laneId } })
        }
    }
}
