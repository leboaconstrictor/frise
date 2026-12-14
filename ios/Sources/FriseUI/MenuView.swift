import SwiftUI
import FriseKit

/// Le menu : réglages, pistes, promesse, sauvegardes.
struct MenuView: View {
    @Bindable var store: FriseStore
    @Binding var orient: String
    var perform: (PepinAction) -> Void
    var showPromise: () -> Void
    var startGuide: () -> Void
    var importFile: () -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.palette) private var pal
    @State private var lane: ItemRef?

    var body: some View {
        NavigationStack {
            Form {
                Section("Ma frise") {
                    DatePicker("Date de naissance", selection: Binding(get: { store.frise.birth.date() },
                                                                       set: { d in store.update(force: true) { $0.birth = Day(date: d); $0.sample = nil } }),
                               in: ...store.today.date(), displayedComponents: .date)
                    Picker("Sens de la frise", selection: $orient) {
                        Text("Automatique").tag("auto")
                        Text("Verticale").tag("v")
                        Text("Horizontale").tag("h")
                    }
                    Toggle("Courbe d’humeur", isOn: Binding(get: { store.frise.moodVisible },
                                                            set: { on in store.update(force: true) { $0.showMood = on ? nil : false } }))
                }
                Section("Pistes") {
                    ForEach(store.frise.lanes) { l in
                        Button { lane = .lane(l.id) } label: {
                            HStack {
                                Circle().fill(pal.lane(l.hue)).frame(width: 10, height: 10)
                                Text(l.name.isEmpty ? "Sans nom" : l.name).foregroundStyle(pal.ink)
                                Spacer()
                                Text("\(store.frise.arcs.filter { $0.laneId == l.id }.count + store.frise.events.filter { $0.laneId == l.id }.count)")
                                    .foregroundStyle(pal.muted)
                                Image(systemName: "chevron.right").font(.caption).foregroundStyle(pal.muted)
                            }
                        }
                    }
                    .onMove { from, to in store.update(force: true) { $0.lanes.move(fromOffsets: from, toOffset: to) } }
                    Button { var id = ""; store.update(force: true) { id = $0.newLane().id }; lane = .lane(id) } label: { Label("Nouvelle piste", systemImage: "plus") }
                }
                Section {
                    Button { perform(.poster) } label: { Label("Partager une image de ma frise", systemImage: "square.and.arrow.up") }
                    Button { perform(.read) } label: { Label("Relire ma vie", systemImage: "book") }
                }
                Section {
                    Button { perform(.export) } label: { Label("Exporter une sauvegarde", systemImage: "arrow.down.doc") }
                    Button(action: importFile) { Label("Importer une frise", systemImage: "arrow.up.doc") }
                } header: { Text("Sauvegardes") } footer: {
                    Text("Ta frise est enregistrée sur ce téléphone, avec une copie de secours par jour. L’export crée un fichier que tu peux garder où tu veux ; il se lit aussi dans la version web.")
                }
                Section {
                    Button(action: showPromise) { Label("Notre promesse", systemImage: "hand.raised") }
                    Button(action: startGuide) { Label("Créer ma frise", systemImage: "sparkles") }
                }
                Section {
                    Link(destination: URL(string: "tel:3114")!) { Label("Besoin de parler ? 3114, jour et nuit", systemImage: "phone") }
                } footer: { Text("Numéro national de prévention du suicide : gratuit, pour toi ou pour un proche. En cas d’urgence : 15 ou 112.") }
            }
            .navigationTitle("Menu").inlineTitle()
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() }.bold() } }
            .sheet(item: $lane) { r in
                EditorView(store: store, ref: r, onDelete: { _ in }, onZoom: { _ in }).environment(\.palette, pal)
            }
        }
        .environment(\.locale, Locale(identifier: "fr_FR"))
    }
}
