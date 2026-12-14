import Foundation

public let eraHues: [Double] = [95, 42, 205, 262, 22, 335, 175, 8, 232, 150, 300, 55]
public let laneHues: [Double] = [22, 175, 222, 345, 40, 280, 140, 200, 0, 60]

/// Première teinte de la palette qui n'est pas déjà prise.
public func unusedHue(_ palette: [Double], _ used: [Double]) -> Double {
    palette.first { !used.contains($0) } ?? palette[used.count % palette.count]
}

public func defaultLanes() -> [Lane] {
    [Lane(name: "Moments", hue: 22), Lane(name: "Lieux", hue: 175), Lane(name: "Études & travail", hue: 222),
     Lane(name: "Amour", hue: 345), Lane(name: "Projets & passions", hue: 40)]
}

public extension Frise {
    /// La frise d'exemple montrée au premier lancement (la même que sur le web).
    static func sample() -> Frise {
        let m = "l-moments", p = "l-lieux", w = "l-travail", a = "l-amour", x = "l-projets"
        func d(_ s: String) -> Day { Day(iso: s)! }
        func arc(_ l: String, _ t: String, _ s: String, _ e: String?) -> Arc { Arc(laneId: l, title: t, start: d(s), end: e.map(d)) }
        func ev(_ l: String, _ t: String, _ s: String, _ mood: Mood? = nil, _ note: String = "") -> Moment { Moment(laneId: l, title: t, date: d(s), mood: mood, note: note) }
        return Frise(
            birth: d("1997-03-14"),
            lanes: [Lane(id: m, name: "Moments", hue: 22), Lane(id: p, name: "Lieux", hue: 175), Lane(id: w, name: "Études & travail", hue: 222),
                    Lane(id: a, name: "Amour", hue: 345), Lane(id: x, name: "Projets & passions", hue: 40)],
            eras: [
                Era(title: "Enfance", start: d("1997-03-01"), end: d("2009-09-01"), hue: 95, mood: .good, note: "Les étés chez les grands-parents, les cabanes, le vélo jusqu’à la tombée de la nuit."),
                Era(title: "Adolescence", start: d("2009-09-01"), end: d("2015-09-01"), hue: 42, mood: .neutral),
                Era(title: "Les années étudiantes", start: d("2015-09-01"), end: d("2020-09-01"), hue: 205, mood: .good, note: "Lyon, puis Montréal. Les années où tout a commencé à se dessiner."),
                Era(title: "Premiers pas à Paris", start: d("2020-09-01"), end: d("2024-01-01"), hue: 262, mood: .hard, note: "Un premier vrai job, une ville trop grande, et l’impression de courir sans savoir après quoi."),
                Era(title: "Le grand virage", start: d("2024-01-01"), end: nil, hue: 22, mood: .bright, note: "Démission, freelance, et l’impression de reprendre la main."),
            ],
            arcs: [
                arc(p, "Nantes", "1997-03-01", "2015-09-01"), arc(p, "Lyon", "2015-09-01", "2020-08-01"),
                arc(p, "Erasmus à Montréal", "2018-01-01", "2018-07-01"), arc(p, "Paris", "2020-09-01", nil),
                arc(w, "Lycée", "2012-09-01", "2015-07-01"), arc(w, "Licence", "2015-09-01", "2018-07-01"),
                arc(w, "Master", "2018-09-01", "2020-07-01"), arc(w, "Stage de fin d’études", "2020-01-01", "2020-07-01"),
                arc(w, "Premier CDI", "2020-10-01", "2023-12-01"), arc(w, "Freelance", "2024-02-01", nil),
                arc(a, "Première histoire sérieuse", "2016-04-01", "2019-02-01"), arc(a, "Relation avec T.", "2021-05-01", "2023-09-01"),
                arc(x, "Guitare", "2010-01-01", "2017-01-01"), arc(x, "Le groupe", "2013-01-01", "2015-07-01"), arc(x, "Course à pied", "2022-03-01", nil),
            ],
            events: [
                ev(m, "Naissance", "1997-03-14"), ev(m, "Bac", "2015-07-06", .bright), ev(m, "Départ pour Lyon", "2015-09-01"),
                ev(m, "Arrivée à Montréal", "2018-01-08", .bright), ev(m, "Premier appart seul", "2020-09-15", .good),
                ev(m, "Premier semi-marathon", "2023-04-16", .bright), ev(m, "Démission", "2023-11-30", .good, "Le jour le plus effrayant et le plus libérateur."),
                ev(m, "Premier client freelance", "2024-03-04", .bright), ev(a, "Rupture", "2019-02-10", .veryHard), ev(a, "Rencontre", "2021-05-22", .bright),
                ev(x, "Premier concert", "2014-06-21", .bright, "Fête de la musique, devant 40 personnes."),
            ],
            sample: true)
    }
}

/// Les quatre engagements de Frise, affichés dans la mise en route et le menu.
public let promesse: [(title: String, detail: String)] = [
    ("Gratuit pour toujours", "ta frise, tes ères, tes moments et l’export ne deviendront jamais payants"),
    ("Aucune publicité", "jamais, nulle part"),
    ("Aucune IA ne lit ta frise", "ce que tu écris n’est analysé par personne"),
    ("Tes souvenirs restent sur ton téléphone", "rien n’est envoyé sur internet, sauf si tu exportes"),
]
