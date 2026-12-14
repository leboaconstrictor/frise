import Foundation
import Testing
@testable import FriseKit

func mine() -> Frise { var f = Frise.sample(); f.sample = nil; return f }

@Suite("Pépin")
struct PepinTests {
    @Test func exempleDitBonjour() {
        let t = Pepin.tips(Frise.sample(), today: d("2026-12-14"), state: PepinState())
        #expect(t.first?.id == "once:hello")
    }

    @Test func filetDeSecurite() {
        var f = mine(); let today = d("2026-12-10")
        f.checkin(.veryHard, year: 2026, month: 9, today: today)
        f.checkin(.veryHard, year: 2026, month: 10, today: today)
        #expect(Pepin.careNeeded(f, today: today) == nil)
        f.checkin(.veryHard, year: 2026, month: 11, today: today)
        let last = Pepin.careNeeded(f, today: today)
        #expect(last != nil)
        let tips = Pepin.tips(f, today: today, state: PepinState())
        #expect(tips.first?.id.hasPrefix("care:") == true)
        #expect(tips.first?.text.contains("3114") == true && tips.first?.text.contains("15 ou le 112") == true)
        #expect(tips.first?.buttons.first?.action == .call3114)
        // Fermé : ne revient pas pour le même épisode, même des mois plus tard.
        var s = PepinState(); s.dismiss(tips[0].id, today: today)
        #expect(!Pepin.tips(f, today: d("2026-12-30"), state: s).contains { $0.id.hasPrefix("care:") })
    }

    @Test func uneHumeurMeilleureEntreTempsNeDeclenchePas() {
        var f = mine(); let today = d("2026-12-10")
        f.checkin(.veryHard, year: 2026, month: 9, today: today)
        f.checkin(.neutral, year: 2026, month: 10, today: today)
        f.checkin(.veryHard, year: 2026, month: 11, today: today)
        #expect(Pepin.careNeeded(f, today: today) == nil)
    }

    @Test func souvenirsDursAnciensNeDeclenchentPas() {
        var f = mine(); f.events.removeAll { $0.mood != nil }
        for s in ["2010-02-01", "2010-03-01", "2010-04-01"] { f.addMoment(d(s), title: "Deuil", mood: .veryHard) }
        #expect(Pepin.careNeeded(f, today: d("2026-12-10")) == nil)
    }

    @Test func pasDeFiletSurLExemple() {
        var f = Frise.sample()
        for m in [9, 10, 11] { f.events.append(Moment(laneId: "l-moments", title: "", date: Day(y: 2026, m: m, d: 28)!, mood: .veryHard)) }
        f.sample = true
        #expect(!Pepin.tips(f, today: d("2026-12-10"), state: PepinState()).contains { $0.id.hasPrefix("care:") })
    }

    @Test func anniversaire() {
        let t = Pepin.tips(mine(), today: d("2027-03-14"), state: PepinState()).first { $0.id == "bday:2027" }
        #expect(t?.text.contains("30 ans aujourd’hui") == true)
        #expect(t?.buttons.first?.action == .addMomentOn(d("2027-03-14"), title: "Mes 30 ans", focusNote: true))
        #expect(Pepin.tips(mine(), today: d("2027-03-17"), state: PepinState()).contains { $0.id == "bday:2027" })
        #expect(!Pepin.tips(mine(), today: d("2027-03-20"), state: PepinState()).contains { $0.id.hasPrefix("bday:") })
    }

    @Test func nouvelAn() {
        let t = Pepin.tips(mine(), today: d("2027-01-03"), state: PepinState()).first { $0.id == "newyear:2027" }
        #expect(t?.text.contains("Si 2026 était un chapitre") == true)
        #expect(t?.buttons.first?.action == .addMomentOn(d("2026-12-31"), title: "2026 : ", focusNote: false))
        #expect(!Pepin.tips(mine(), today: d("2027-01-08"), state: PepinState()).contains { $0.id.hasPrefix("newyear:") })
    }

    @Test func debutDEre() {
        let t = Pepin.tips(mine(), today: d("2026-12-14"), state: PepinState()).first { $0.id.hasPrefix("start:") }
        #expect(t?.text.contains("Adolescence") == true)
        #expect(t?.buttons.first?.action == .addMomentOn(d("2009-09-01"), title: "", focusNote: false))
    }

    @Test func ilYaXAns() {
        // « Rencontre » le 22 mai 2021 → le 24 mai 2026, il y a 5 ans à 2 jours près.
        let o = Pepin.onThisDay(mine(), today: d("2026-05-24"))
        #expect(o?.title == "Rencontre" && o?.yearsAgo == 5 && o?.delta == 2)
    }

    @Test func bilanDuMoisSeulementEnFinOuDebutDeMois() {
        #expect(Pepin.monthToReview(d("2026-12-24"))! == (2026, 12))
        #expect(Pepin.monthToReview(d("2027-01-06"))! == (2026, 12))
        #expect(Pepin.monthToReview(d("2026-12-14")) == nil)
    }

    @Test func unSeulConseilSpontaneParJour() {
        var s = PepinState()
        let today = d("2026-12-14")
        #expect(Pepin.spontaneous(mine(), today: today, state: s) != nil)
        s.lastAuto = today
        #expect(Pepin.spontaneous(mine(), today: today, state: s) == nil)
    }

    @Test func unConseilFermeRevientAuBoutDe7Jours() {
        var s = PepinState(); let today = d("2026-12-14")
        s.dismiss("moments", today: today)
        #expect(s.isDismissed("moments", today: d("2026-12-20")))
        #expect(!s.isDismissed("moments", today: d("2026-12-21")))
        s.dismiss("once:hello", today: today)
        #expect(s.isDismissed("once:hello", today: d("2030-01-01")))
    }

    @Test func lesCategoriesNeContiennentJamaisDeContenu() {
        var f = mine(); f.eras[0].title = "SECRET"
        for t in Pepin.tips(f, today: d("2027-01-03"), state: PepinState()) { #expect(!t.kind.contains("SECRET") && !t.kind.contains(":")) }
    }
}
