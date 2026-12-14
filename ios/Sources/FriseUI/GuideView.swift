import SwiftUI
import FriseKit

/// Mise en route : quelques questions, deux minutes, et la frise prend forme.
/// Les réponses ne sont pas perdues si on ferme : elles restent jusqu'à la fin (défaut relevé sur le web).
struct GuideView: View {
    var today: Day
    var onFinish: (Frise) -> Void
    var onClose: () -> Void
    @State private var g = GuideAnswers()
    @State private var step = 0
    @State private var eras: [SuggestedEra] = []
    @State private var birthDate = Date()
    @Environment(\.palette) private var pal

    enum Step: Int, CaseIterable { case intro, birth, places, work, love, moments, eras }
    var current: Step { Step(rawValue: step) ?? .intro }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    if step > 0 { progress }
                    content
                }
                .padding(.horizontal, 22).padding(.vertical, 12)
                .frame(maxWidth: 560)
                .frame(maxWidth: .infinity)
            }
            .scrollDismissesKeyboard(.interactively)
            .safeAreaInset(edge: .bottom) { footer }
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Fermer", action: onClose) }
                if step > 0 { ToolbarItem(placement: .navigation) { Button { withAnimation { step -= 1 } } label: { Label("Retour", systemImage: "chevron.left") } } }
            }
            .background(pal.bg.ignoresSafeArea())
        }
        .environment(\.locale, Locale(identifier: "fr_FR"))
        .onAppear { if g.birth == nil { birthDate = today.adding(years: -25).date() } }
    }

    var progress: some View {
        HStack(spacing: 5) {
            ForEach(1..<Step.allCases.count, id: \.self) { i in
                Capsule().fill(i <= step ? pal.accent : pal.hairline).frame(height: 4)
            }
        }
        .accessibilityElement().accessibilityLabel("Étape \(step) sur \(Step.allCases.count - 1)")
    }

    @ViewBuilder var content: some View {
        switch current {
        case .intro:
            HStack(alignment: .center, spacing: 12) {
                PepinFace(face: .happy, hue: 38, size: 64)
                Text("Salut, moi c’est Pépin ! Je vais t’aider à dessiner ta vie.").font(.callout)
                    .padding(12).background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(pal.hairline))
            }
            HStack(spacing: 3) {
                ForEach(Array([(95.0, 3.0), (42, 2), (205, 2.2), (262, 1.6), (22, 1.2)].enumerated()), id: \.offset) { _, x in
                    RoundedRectangle(cornerRadius: 8, style: .continuous).fill(pal.eraGradient(x.0)).frame(maxWidth: .infinity).layoutPriority(x.1)
                        .frame(width: CGFloat(x.1) * 40)
                }
            }
            .frame(height: 64).frame(maxWidth: .infinity)
            Text("Ta vie, en un coup d’œil.").font(.largeTitle.bold())
            Text("Quelques questions, deux minutes, et ta frise prend forme : tes lieux, tes études, tes histoires, tes grands moments. Tu pourras tout modifier ensuite.")
                .foregroundStyle(pal.muted)
            PromesseView()
        case .birth:
            header("Quand commence ton histoire ?", "Ta date de naissance pose le début de la frise. Elle reste sur ton téléphone.")
            DatePicker("Date de naissance", selection: $birthDate, in: Day(y: 1900, m: 1, d: 1)!.date()...today.date(), displayedComponents: .date)
                .wheelDatePicker()
                .labelsHidden()
                .frame(maxWidth: .infinity)
        case .places:
            header("Où as-tu vécu ?", "Les villes, les pays, les déménagements. Laisse « À » vide si tu y vis encore.")
            RowsEditor(rows: $g.places, placeholder: "Ville ou pays", today: today)
        case .work:
            header("Tes études et ton travail", "Lycée, diplômes, jobs, projets pro… Les années suffisent.")
            RowsEditor(rows: $g.work, placeholder: "Ex. Licence de droit", today: today)
        case .love:
            header("Les personnes qui ont compté", "Relations, histoires d’amour. Seulement si tu en as envie : cette étape est facultative.")
            RowsEditor(rows: $g.love, placeholder: "Un prénom, une initiale…", today: today)
        case .moments:
            header("Des jours que tu n’oublieras pas", "Une rencontre, un départ, une victoire, une perte…")
            MomentsEditor(rows: $g.moments, birth: g.birth ?? today, today: today)
        case .eras:
            header("Voici tes chapitres", "Je les ai proposés à partir de tes réponses. Renomme-les comme tu le sens, et dis comment tu as vécu chacun d’eux : ça dessine ta courbe d’humeur.")
            ForEach($eras) { $e in
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        RoundedRectangle(cornerRadius: 5).fill(pal.eraGradient(e.hue)).frame(width: 10, height: 34)
                        VStack(alignment: .leading, spacing: 2) {
                            TextField("Nom du chapitre", text: $e.title).font(.headline)
                            Text(Day.range(e.start, e.end)).font(.caption).foregroundStyle(pal.muted)
                        }
                    }
                    MoodPicker(selection: e.mood) { m in e.mood = e.mood == m ? nil : m }
                }
                .padding(14)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(pal.band(e.hue)))
            }
        }
    }

    func header(_ t: String, _ s: String) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(t).font(.title.bold())
            Text(s).foregroundStyle(pal.muted)
        }
    }

    var footer: some View {
        HStack {
            if [.places, .work, .love, .moments].contains(current) {
                Button("Passer") { next() }.foregroundStyle(pal.muted)
            }
            Spacer()
            Button(action: next) {
                Text(current == .intro ? "Commencer" : current == .eras ? "Voir ma frise" : "Continuer")
                    .font(.headline).padding(.horizontal, 22).padding(.vertical, 12)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
        }
        .padding(.horizontal, 22).padding(.vertical, 12)
        .background(.bar)
    }

    func next() {
        Haptics.tap()
        switch current {
        case .birth: g.birth = Day(date: birthDate)
        case .moments: eras = Guide.suggestEras(g, today: today)
        case .eras:
            if let f = Guide.build(g, eras: eras) { onFinish(f) }
            return
        default: break
        }
        withAnimation(.snappy) { step += 1 }
    }
}

struct PromesseView: View {
    @Environment(\.palette) private var pal
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(promesse, id: \.title) { p in
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                    (Text(p.title).bold() + Text(" — \(p.detail)").foregroundColor(pal.muted)).font(.subheadline)
                }
            }
        }
        .padding(16)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(pal.hairline.opacity(0.6)))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Notre promesse. " + promesse.map { "\($0.title), \($0.detail)." }.joined(separator: " "))
    }
}

struct RowsEditor: View {
    @Binding var rows: [GuideAnswers.Row]
    let placeholder: String
    let today: Day
    @Environment(\.palette) private var pal
    var body: some View {
        VStack(spacing: 10) {
            ForEach($rows) { $r in
                HStack(spacing: 8) {
                    TextField(placeholder, text: $r.title).textFieldStyle(.roundedBorder)
                    YearField(label: "De", value: $r.from, max: today.year)
                    Text("→").foregroundStyle(pal.muted)
                    YearField(label: "À", value: $r.to, max: today.year + 5)
                    Button { rows.removeAll { $0.id == r.id } } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(pal.muted) }
                        .buttonStyle(.plain).accessibilityLabel("Retirer")
                }
            }
            Button { rows.append(.init()) } label: { Label("Ajouter", systemImage: "plus") }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

struct YearField: View {
    let label: String
    @Binding var value: Int?
    let max: Int
    var body: some View {
        TextField(label, text: Binding(
            get: { value.map(String.init) ?? "" },
            set: { s in
                let digits = String(s.filter(\.isNumber).prefix(4))
                if let y = Int(digits), digits.count == 4 { value = Swift.min(Swift.max(y, 1900), max) } else { value = digits.isEmpty ? nil : value }
            }))
        .numberKeyboard()
        .textFieldStyle(.roundedBorder)
        .frame(width: 66)
        .multilineTextAlignment(.center)
        .accessibilityLabel(label == "De" ? "Année de début" : "Année de fin")
    }
}

struct MomentsEditor: View {
    @Binding var rows: [GuideAnswers.MomentRow]
    let birth: Day
    let today: Day
    @Environment(\.palette) private var pal
    var body: some View {
        VStack(spacing: 12) {
            ForEach($rows) { $r in
                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        TextField("Ex. Mon premier concert", text: $r.title).textFieldStyle(.roundedBorder)
                        Button { rows.removeAll { $0.id == r.id } } label: { Image(systemName: "xmark.circle.fill").foregroundStyle(pal.muted) }
                            .buttonStyle(.plain).accessibilityLabel("Retirer")
                    }
                    DatePicker("Date", selection: Binding(get: { (r.date ?? today).date() }, set: { r.date = Day(date: $0) }),
                               in: birth.date()...today.date(), displayedComponents: .date)
                        .font(.subheadline)
                }
            }
            Button { rows.append(.init()) } label: { Label("Ajouter", systemImage: "plus") }
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
