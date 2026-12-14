import SwiftUI
import FriseKit

/// Fiche d'un élément (ère, arc, moment ou piste). Chaque modification est enregistrée tout de suite.
struct EditorView: View {
    @Bindable var store: FriseStore
    let ref: ItemRef
    var focusNote = false
    var onDelete: (String) -> Void
    var onZoom: (ItemRef) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal
    @FocusState private var focus: Field?
    @State private var confirmDelete = false
    enum Field { case title, note }

    var body: some View {
        NavigationStack {
            Form {
                switch ref {
                case .era(let id): if let b = binding(\.eras, id) { eraForm(b) }
                case .arc(let id): if let b = binding(\.arcs, id) { arcForm(b) }
                case .moment(let id): if let b = binding(\.events, id) { momentForm(b) }
                case .lane(let id): if let b = binding(\.lanes, id) { laneForm(b) }
                }
                Section {
                    if case .lane = ref {} else {
                        Button { dismiss(); onZoom(ref) } label: { Label("Voir sur la frise", systemImage: "scope") }
                    }
                    Button(role: .destructive) { confirmDelete = true } label: { Label("Supprimer", systemImage: "trash") }
                        .disabled({ if case .lane = ref { return store.frise.lanes.count < 2 }; return false }())
                }
            }
            .navigationTitle(kindName)
            .inlineTitle()
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() }.bold() } }
            .confirmationDialog(deleteQuestion, isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Supprimer", role: .destructive) {
                    let name = store.frise.title(of: ref)
                    store.update(force: true) { $0.remove(ref) }
                    dismiss()
                    onDelete(name.isEmpty ? "Supprimé" : "« \(name) » supprimé")
                }
            }
            .onAppear { focus = focusNote ? .note : (store.frise.title(of: ref).isEmpty ? .title : nil) }
        }
        .environment(\.locale, Locale(identifier: "fr_FR"))
    }

    var kindName: String {
        switch ref { case .era: "Ère"; case .arc: "Arc"; case .moment: "Moment"; case .lane: "Piste" }
    }
    var deleteQuestion: String {
        if case .lane(let id) = ref {
            let n = store.frise.arcs.filter { $0.laneId == id }.count + store.frise.events.filter { $0.laneId == id }.count
            if n > 0 { return "Supprimer cette piste et les \(n) éléments qu’elle contient ? Tu pourras annuler." }
        }
        return "Supprimer « \(store.frise.title(of: ref).isEmpty ? "sans titre" : store.frise.title(of: ref)) » ? Tu pourras annuler."
    }

    /// Liaison vers un élément du tableau : lecture dans la frise, écriture via le magasin (annulable).
    func binding<T: Identifiable & Equatable>(_ kp: WritableKeyPath<Frise, [T]>, _ id: T.ID) -> Binding<T>? {
        guard let current = store.frise[keyPath: kp].first(where: { $0.id == id }) else { return nil }
        return Binding(
            get: { store.frise[keyPath: kp].first { $0.id == id } ?? current },
            set: { new in store.update { f in if let i = f[keyPath: kp].firstIndex(where: { $0.id == id }) { f[keyPath: kp][i] = new; f.sample = nil } } })
    }

    func dayBinding(_ b: Binding<Day>) -> Binding<Date> {
        Binding(get: { b.wrappedValue.date() }, set: { b.wrappedValue = Day(date: $0) })
    }

    // MARK: Formulaires

    @ViewBuilder func titleField(_ t: Binding<String>, _ placeholder: String) -> some View {
        TextField(placeholder, text: t, axis: .vertical)
            .font(.title3.weight(.semibold))
            .focused($focus, equals: .title)
            .submitLabel(.done)
    }
    @ViewBuilder func noteField(_ t: Binding<String>) -> some View {
        Section("Ce que j’en retiens") {
            TextField("Une phrase, un souvenir, une odeur…", text: t, axis: .vertical)
                .lineLimit(4...12)
                .focused($focus, equals: .note)
        }
    }

    @ViewBuilder func spanFields<T: TimeSpan>(_ b: Binding<T>) -> some View {
        DatePicker("Début", selection: dayBinding(b.start), displayedComponents: .date)
        Toggle("Toujours en cours", isOn: Binding(get: { b.wrappedValue.isOngoing }, set: { on in
            var x = b.wrappedValue; x.setOngoing(on, today: store.today); b.wrappedValue = x }))
        if b.wrappedValue.end != nil {
            DatePicker("Fin", selection: Binding(get: { (b.wrappedValue.end ?? store.today).date() },
                                                 set: { b.wrappedValue.end = max(Day(date: $0), b.wrappedValue.start) }),
                       in: b.wrappedValue.start.date()..., displayedComponents: .date)
        }
        Text(durationText(b.wrappedValue.start, b.wrappedValue.end(or: store.today)))
            .font(.footnote).foregroundStyle(pal.muted)
    }

    @ViewBuilder func eraForm(_ e: Binding<Era>) -> some View {
        Section { titleField(e.title, "Nom de l’ère (ex. Les années Lyon)") }
        Section("Quand") { spanFields(e) }
        Section("Comment je l’ai vécue") {
            MoodPicker(selection: e.wrappedValue.mood) { m in e.wrappedValue.mood = e.wrappedValue.mood == m ? nil : m }
                .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
        }
        Section("Couleur") { Swatches(hues: eraHues, selection: e.hue, era: true) }
        noteField(e.note)
    }

    @ViewBuilder func arcForm(_ a: Binding<Arc>) -> some View {
        Section {
            titleField(a.title, "Titre (ex. Lyon, Master, Guitare)")
            LanePicker(store: store, selection: a.laneId)
        }
        Section("Quand") { spanFields(a) }
        noteField(a.note)
    }

    @ViewBuilder func momentForm(_ m: Binding<Moment>) -> some View {
        Section {
            titleField(m.title, "Que s’est-il passé ?")
            LanePicker(store: store, selection: m.laneId)
            DatePicker("Date", selection: dayBinding(m.date), displayedComponents: .date)
        }
        Section("Comment je l’ai vécu") {
            MoodPicker(selection: m.wrappedValue.mood) { x in m.wrappedValue.mood = m.wrappedValue.mood == x ? nil : x }
                .listRowInsets(EdgeInsets(top: 10, leading: 10, bottom: 10, trailing: 10))
        }
        noteField(m.note)
    }

    @ViewBuilder func laneForm(_ l: Binding<Lane>) -> some View {
        Section { TextField("Nom de la piste", text: l.name).font(.title3.weight(.semibold)).focused($focus, equals: .title) }
        Section("Couleur") { Swatches(hues: laneHues, selection: l.hue, era: false) }
    }
}

struct Swatches: View {
    let hues: [Double]
    @Binding var selection: Double
    let era: Bool
    @Environment(\.palette) private var pal
    var body: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 6), spacing: 10) {
            ForEach(hues, id: \.self) { h in
                Button { selection = h } label: {
                    Circle().fill(era ? AnyShapeStyle(pal.eraGradient(h)) : AnyShapeStyle(pal.lane(h)))
                        .frame(width: 34, height: 34)
                        .overlay(Circle().stroke(pal.ink, lineWidth: selection == h ? 2.5 : 0).padding(-4))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Couleur \(Int(h))")
                .accessibilityAddTraits(selection == h ? .isSelected : [])
            }
        }
        .padding(.vertical, 6)
    }
}

struct LanePicker: View {
    @Bindable var store: FriseStore
    @Binding var selection: String
    var body: some View {
        Picker("Piste", selection: $selection) {
            ForEach(store.frise.lanes) { l in Text(l.name.isEmpty ? "Sans nom" : l.name).tag(l.id) }
        }
    }
}
