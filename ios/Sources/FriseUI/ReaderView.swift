import SwiftUI
import FriseKit

/// Relire sa vie comme un livre : un chapitre par ère, avec ses lieux, ses histoires et ses moments.
struct ReaderView: View {
    let frise: Frise
    let today: Day
    @State var index: Int = 0
    var onClose: () -> Void
    @Environment(\.palette) private var pal

    var eras: [Era] { frise.sortedEras }

    var body: some View {
        ZStack(alignment: .top) {
            if eras.isEmpty {
                ContentUnavailableView("Pas encore de chapitre", systemImage: "book.closed", description: Text("Ajoute une ère pour pouvoir relire ta vie."))
            } else {
                TabView(selection: $index) {
                    ForEach(Array(eras.enumerated()), id: \.element.id) { i, e in chapter(e, number: i + 1).tag(i) }
                }
                .pagedTabs()
                .ignoresSafeArea()
            }
            HStack {
                Text(eras.isEmpty ? "" : "Chapitre \(index + 1) sur \(eras.count)").font(.footnote.weight(.semibold)).foregroundStyle(.secondary)
                Spacer()
                Button(action: onClose) {
                    Image(systemName: "xmark").font(.body.weight(.bold)).frame(width: 36, height: 36).background(.ultraThinMaterial, in: Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Fermer")
            }
            .padding(.horizontal, 20).padding(.top, 8)
        }
        .environment(\.locale, Locale(identifier: "fr_FR"))
    }

    func chapter(_ e: Era, number: Int) -> some View {
        let end = e.end(or: today)
        let arcs = frise.arcs.filter { $0.start <= end && $0.end(or: today) >= e.start }.sorted { $0.start < $1.start }
        let evs = frise.events.filter { $0.date >= e.start && $0.date <= end }.sorted { $0.date < $1.date }
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Spacer(minLength: 70)
                Text("Chapitre \(number)").font(.subheadline.weight(.semibold)).foregroundStyle(pal.eraInk(e.hue).opacity(0.7))
                Text(e.title.isEmpty ? "Sans titre" : e.title).font(.system(size: 40, weight: .bold, design: .serif)).foregroundStyle(pal.eraInk(e.hue))
                Text("\(Day.range(e.start, e.end)) · \(durationText(e.start, end))\(e.mood.map { " · \($0.label)" } ?? "")")
                    .font(.callout).foregroundStyle(pal.eraInk(e.hue).opacity(0.75))
                if !e.note.isEmpty {
                    Text(e.note).font(.system(.title3, design: .serif)).foregroundStyle(pal.eraInk(e.hue)).lineSpacing(4).padding(.top, 6)
                }
                if !arcs.isEmpty { list("Ce qui a compté", arcs.map { ($0.title, "\($0.start.year)–\($0.end.map { String($0.year) } ?? "…")", frise.lane($0.laneId).hue) }, e.hue) }
                if !evs.isEmpty { list("Les moments", evs.map { ($0.title, $0.date.longText, frise.lane($0.laneId).hue) }, e.hue) }
                Spacer(minLength: 60)
            }
            .padding(.horizontal, 28)
            .frame(maxWidth: 620, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .background(pal.eraGradient(e.hue).opacity(0.55).ignoresSafeArea())
        .background(pal.bg.ignoresSafeArea())
        .accessibilityElement(children: .contain)
    }

    func list(_ title: String, _ rows: [(String, String, Double)], _ hue: Double) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title.uppercased()).font(.caption.weight(.bold)).kerning(0.8).foregroundStyle(pal.eraInk(hue).opacity(0.6))
            ForEach(Array(rows.enumerated()), id: \.offset) { _, r in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Circle().fill(pal.lane(r.2)).frame(width: 8, height: 8)
                    Text(r.0.isEmpty ? "Sans titre" : r.0).font(.body.weight(.medium)).foregroundStyle(pal.eraInk(hue))
                    Spacer()
                    Text(r.1).font(.footnote).foregroundStyle(pal.eraInk(hue).opacity(0.65))
                }
            }
        }
        .padding(.top, 10)
    }
}
