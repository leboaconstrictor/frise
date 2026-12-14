import SwiftUI
import FriseKit

/// L'affiche à partager : le ruban des ères et les chapitres. Rien d'autre (pas de notes, pas d'humeurs).
struct PosterView: View {
    let frise: Frise
    let today: Day
    var palette: Palette = Palette(.light)

    var body: some View {
        let eras = frise.sortedEras
        let total = Double(max(today.serial - frise.birth.serial, 1))
        VStack(alignment: .leading, spacing: 34) {
            Text("Ma vie").font(.system(size: 76, weight: .bold)).foregroundStyle(palette.ink)
            Text("\(frise.birth.year) – aujourd’hui").font(.system(size: 34)).foregroundStyle(palette.muted)
            GeometryReader { geo in
                HStack(spacing: 6) {
                    ForEach(eras) { e in
                        let w = Double(e.end(or: today).serial - e.start.serial) / total
                        RoundedRectangle(cornerRadius: 18, style: .continuous).fill(palette.eraGradient(e.hue))
                            .frame(width: max(8, geo.size.width * w - 6))
                    }
                }
            }
            .frame(height: 150)
            VStack(alignment: .leading, spacing: 22) {
                ForEach(eras) { e in
                    HStack(spacing: 20) {
                        RoundedRectangle(cornerRadius: 7).fill(palette.eraGradient(e.hue)).frame(width: 30, height: 56)
                        VStack(alignment: .leading, spacing: 4) {
                            Text(e.title.isEmpty ? "Sans titre" : e.title).font(.system(size: 38, weight: .semibold)).foregroundStyle(palette.ink)
                            Text(Day.range(e.start, e.end)).font(.system(size: 26)).foregroundStyle(palette.muted)
                        }
                    }
                }
            }
            Spacer()
            HStack {
                Spacer()
                Text("Dessiné avec Frise").font(.system(size: 26, weight: .medium)).foregroundStyle(palette.muted)
            }
        }
        .padding(80)
        .frame(width: 1080, height: 1350, alignment: .topLeading)
        .background(palette.bg)
    }

    @MainActor static func render(_ f: Frise, today: Day) -> CGImage? {
        let r = ImageRenderer(content: PosterView(frise: f, today: today))
        r.scale = 1
        return r.cgImage
    }
}

struct PosterSheet: View {
    let frise: Frise
    let today: Day
    @Environment(\.dismiss) private var dismiss
    @State private var image: CGImage?

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                if let image {
                    let img = Image(decorative: image, scale: 1)
                    img.resizable().scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .shadow(color: .black.opacity(0.15), radius: 20, y: 10)
                        .padding(.horizontal, 30)
                        .accessibilityLabel("Aperçu de l’image de ta frise")
                    ShareLink(item: img, preview: SharePreview("Ma frise", image: img)) {
                        Label("Partager l’image", systemImage: "square.and.arrow.up").font(.headline).padding(.horizontal, 20).padding(.vertical, 10)
                    }
                    .buttonStyle(.borderedProminent).buttonBorderShape(.capsule)
                    Text("L’image montre seulement tes chapitres : ni tes notes, ni tes humeurs.").font(.footnote).foregroundStyle(.secondary)
                } else { ProgressView() }
            }
            .padding(.vertical)
            .navigationTitle("Image de ma frise").inlineTitle()
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("OK") { dismiss() } } }
            .task { image = PosterView.render(frise, today: today) }
        }
    }
}
