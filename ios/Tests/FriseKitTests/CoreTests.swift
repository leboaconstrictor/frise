import Foundation
import Testing
@testable import FriseKit

func d(_ s: String) -> Day { Day(iso: s)! }

@Suite("Dates")
struct DayTests {
    @Test func allerRetour() {
        for s in ["1970-01-01", "1997-03-14", "2000-02-29", "2026-12-31", "1900-03-01", "0001-01-01"] { #expect(d(s).iso == s) }
        #expect(Day(iso: "1970-01-01")!.serial == 0)
    }
    @Test func refuseLesDatesImpossibles() {
        for s in ["2023-02-29", "2023-02-30", "2026-13-01", "2026-00-10", "2026-1-1", "abcd-ef-gh", "", "2026-01-01T00", "٢٠٢٦-٠١-٠١"] { #expect(Day(iso: s) == nil, "\(s)") }
    }
    @Test func calculs() {
        #expect(d("2024-01-31").adding(months: 1) == d("2024-02-29"))
        #expect(d("2024-02-29").sameDay(inYear: 2025) == d("2025-02-28"))
        #expect(Day.years(from: d("1997-03-14"), to: d("2027-03-13")) == 29)
        #expect(Day.years(from: d("1997-03-14"), to: d("2027-03-14")) == 30)
        #expect(d("2026-12-14").endOfMonth == d("2026-12-31"))
        #expect(d("1997-03-01").longText == "1er mars 1997")
    }
}

@Suite("Lecture des fichiers")
struct SanitizeTests {
    /// Un export réel de la version web (format `frise.v2`).
    let web = """
    {"birth":"1997-03-14","showMood":false,"lanes":[{"id":"a","name":"Moments","hue":22},{"id":"b","name":"Lieux","hue":175}],
     "eras":[{"id":"e1","title":"Enfance","start":"1997-03-01","end":"2009-09-01","hue":95,"mood":1,"note":"Les étés"},
             {"id":"e2","title":"Maintenant","start":"2024-01-01","end":null,"_end":"2025-06-01","hue":22,"note":""}],
     "arcs":[{"id":"r1","laneId":"b","title":"Nantes","start":"1997-03-01","end":"2015-09-01","note":""}],
     "events":[{"id":"v1","laneId":"a","title":"Bac","date":"2015-07-06","mood":2,"note":""}]}
    """

    @Test func litUnExportWeb() throws {
        let f = try #require(Frise.load(Data(web.utf8)))
        #expect(f.birth == d("1997-03-14"))
        #expect(f.eras.count == 2 && f.arcs.count == 1 && f.events.count == 1)
        #expect(f.eras[0].mood == .good)
        #expect(f.eras[1].isOngoing && f.eras[1].savedEnd == d("2025-06-01"))
        #expect(f.showMood == false)
        #expect(f.events[0].mood == .bright)
    }

    @Test func allerRetourSansPerte() throws {
        let f = try #require(Frise.load(Data(web.utf8)))
        let again = try #require(Frise.load(f.jsonData()))
        #expect(again == f)
        // Et l'export reste lisible par la version web : mêmes clés.
        let obj = try #require(try JSONSerialization.jsonObject(with: f.exportData()) as? [String: Any])
        #expect(Set(obj.keys).isSuperset(of: ["birth", "lanes", "eras", "arcs", "events"]))
        let era = try #require((obj["eras"] as? [[String: Any]])?[1])
        #expect(era["_end"] as? String == "2025-06-01")
    }

    @Test func repareCeQuiPeutLEtre() throws {
        let abime = """
        {"birth":"1997-03-14","lanes":[],"eras":[{"start":"2010-01-01","end":"2001-01-01","hue":"x","mood":7},{"start":"pas une date"},42],
         "arcs":[{"id":"z","laneId":"disparue","title":12,"start":"2000-01-01"},{"id":"z","start":"2001-01-01"}],"events":"rien"}
        """
        let f = try #require(Frise.load(Data(abime.utf8)))
        #expect(f.lanes.count == 5)                               // pistes par défaut
        #expect(f.eras.count == 1)                                // la date impossible est écartée
        #expect(f.eras[0].end == f.eras[0].start)                 // fin avant début : ramenée au début
        #expect(f.eras[0].hue == 205 && f.eras[0].mood == nil)
        #expect(f.arcs.allSatisfy { $0.laneId == f.lanes[0].id }) // piste disparue : rattaché à la première
        #expect(f.arcs[0].title == "12")
        #expect(Set(f.arcs.map(\.id)).count == 2)                 // identifiants en double séparés
        #expect(f.events.isEmpty)
    }

    @Test func refuseCeQuiNEstPasUneFrise() {
        for s in ["", "null", "[]", "{}", "{\"birth\":\"2023-02-30\",\"lanes\":[]}", "<html>", "\"texte\""] { #expect(Frise.load(Data(s.utf8)) == nil, "\(s)") }
    }

    @Test func lExempleEstValide() throws {
        let f = Frise.sample()
        #expect(f.isSample && f.eras.count == 5 && f.arcs.count == 15 && f.events.count == 11)
        #expect(try #require(Frise.load(f.jsonData())) == f)
        #expect(Frise.load(f.exportData())?.sample == nil)
    }
}

@Suite("Modifications")
struct OperationTests {
    @Test func enCoursPuisPlusEnCoursRetrouveLaDate() {
        var e = Era(title: "x", start: d("2020-01-01"), end: d("2022-05-01"), hue: 1)
        e.setOngoing(true, today: d("2026-12-14"))
        #expect(e.end == nil)
        e.setOngoing(false, today: d("2026-12-14"))
        #expect(e.end == d("2022-05-01"))
        var a = Arc(laneId: "l", title: "", start: d("2025-01-01"), end: nil)
        a.setOngoing(false, today: d("2026-12-14"))
        #expect(a.end == d("2026-12-14"))
    }

    @Test func bilanDuMois() {
        var f = Frise.sample(); f.sample = nil
        let m = f.checkin(.good, year: 2026, month: 12, today: d("2026-12-14"))
        #expect(m.date == d("2026-12-14") && m.title == "Bilan de décembre" && m.mood == .good)
        let n = f.checkin(.hard, year: 2026, month: 11, today: d("2026-12-03"))
        #expect(n.date == d("2026-11-30"))
    }

    @Test func supprimerUnePisteEmporteSesElements() {
        var f = Frise.sample()
        f.remove(.lane("l-lieux"))
        #expect(!f.arcs.contains { $0.laneId == "l-lieux" } && f.lanes.count == 4 && f.sample == nil)
        var g = Frise(birth: d("2000-01-01"), lanes: [Lane(name: "seule", hue: 1)])
        g.remove(.lane(g.lanes[0].id))
        #expect(g.lanes.count == 1)                               // il reste toujours une piste
    }

    @Test func rangeesSansChevauchement() {
        let f = Frise.sample()
        let rows = f.arcRows(lane: "l-lieux", today: d("2026-12-14"))
        #expect(rows.count == 2)                                  // Montréal chevauche Lyon
        for row in rows { for (a, b) in zip(row, row.dropFirst()) { #expect(a.end(or: d("2026-12-14")) <= b.start) } }
    }

    @Test func courbeHumeur() {
        let c = MoodCurve(Frise.sample(), today: d("2026-12-14"))
        #expect(!c.isEmpty)
        let rupture = Double(d("2019-02-10").serial)
        #expect(c.value(at: rupture, spread: 100) < -1.5)
        for t in stride(from: Double(d("1997-01-01").serial), to: Double(d("2027-01-01").serial), by: 37) {
            let v = c.value(at: t, spread: 100); #expect(v >= -2 && v <= 2)
        }
    }
}

@Suite("Mise en route")
struct GuideTests {
    @Test func chapitresProposes() {
        var g = GuideAnswers()
        g.birth = d("1997-03-14")
        g.places = [.init(title: "Bordeaux", from: 1997, to: 2015), .init(title: "Paris", from: 2015, to: nil)]
        let eras = Guide.suggestEras(g, today: d("2026-12-14"))
        #expect(eras.map(\.title) == ["Enfance", "Adolescence", "Les années Paris"])
        #expect(eras.last?.end == nil)
        let f = Guide.build(g, eras: eras)!
        #expect(f.arcs.count == 2 && f.arcs[0].start == d("1997-03-14") && f.events.first?.title == "Naissance")
    }
}
