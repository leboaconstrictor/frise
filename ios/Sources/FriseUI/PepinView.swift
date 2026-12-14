import SwiftUI
import FriseKit

/// Pépin : un point coloré au visage simple. Sa couleur suit l'ère affichée.
public struct PepinFace: View {
    var face: Face
    var hue: Double
    var size: CGFloat = 56
    @State private var bob = false
    @State private var blink = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(face: Face, hue: Double = 38, size: CGFloat = 56) { self.face = face; self.hue = hue; self.size = size }

    public var body: some View {
        Canvas { ctx, sz in
            let k = sz.width / 64
            ctx.scaleBy(x: k, y: k)
            ctx.fill(Path(ellipseIn: CGRect(x: 18, y: 55.7, width: 28, height: 5.6)), with: .color(.black.opacity(0.13)))
            var body = ctx
            body.translateBy(x: 0, y: bob ? -1.5 : 0)
            let ball = Path(ellipseIn: CGRect(x: 9, y: 8, width: 46, height: 46))
            body.fill(ball, with: .radialGradient(Gradient(colors: [Color(h: hue, s: 0.88, l: 0.70), Color(h: hue + 24, s: 0.80, l: 0.56)]),
                                                  center: CGPoint(x: 24.6, y: 20.9), startRadius: 0, endRadius: 40))
            var shine = body
            shine.translateBy(x: 24, y: 20.5); shine.rotate(by: .degrees(-20))
            shine.fill(Path(ellipseIn: CGRect(x: -7, y: -4.2, width: 14, height: 8.4)), with: .color(.white.opacity(0.38)))
            let ink = Color(red: 0.11, green: 0.11, blue: 0.12)
            let eyeH: CGFloat = blink ? 0.8 : (face == .think ? 2.6 : 7)
            for x in [24.5, 39.5] as [CGFloat] {
                body.fill(Path(ellipseIn: CGRect(x: x - 2.6, y: 29.5 - eyeH / 2, width: 5.2, height: eyeH)), with: .color(ink))
                if !blink { body.fill(Path(ellipseIn: CGRect(x: x + 0.9 - 0.9, y: 27.3, width: 1.8, height: 1.8)), with: .color(.white)) }
            }
            for x in [18.5, 45.5] as [CGFloat] { body.fill(Path(ellipseIn: CGRect(x: x - 3.4, y: 33.1, width: 6.8, height: 6.8)), with: .color(Color(red: 1, green: 0.37, blue: 0.53).opacity(0.32))) }
            let mouth = Self.mouth(face)
            if face == .happy || face == .wow { body.fill(mouth, with: .color(ink)) }
            else { body.stroke(mouth, with: .color(ink), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)) }
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
        .task {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { bob = true }
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Double.random(in: 3...6)))
                blink = true
                try? await Task.sleep(for: .milliseconds(130))
                blink = false
            }
        }
    }

    static func mouth(_ f: Face) -> Path {
        var p = Path()
        switch f {
        case .smile: p.move(to: CGPoint(x: 27.5, y: 37.5)); p.addQuadCurve(to: CGPoint(x: 36.5, y: 37.5), control: CGPoint(x: 32, y: 41.5))
        case .happy: p.move(to: CGPoint(x: 25.5, y: 36)); p.addQuadCurve(to: CGPoint(x: 38.5, y: 36), control: CGPoint(x: 32, y: 44.5)); p.closeSubpath()
        case .neutral: p.move(to: CGPoint(x: 28.5, y: 39)); p.addLine(to: CGPoint(x: 35.5, y: 39))
        case .sad: p.move(to: CGPoint(x: 27.5, y: 41)); p.addQuadCurve(to: CGPoint(x: 36.5, y: 41), control: CGPoint(x: 32, y: 36.5))
        case .think: p.move(to: CGPoint(x: 28.5, y: 39.5)); p.addQuadCurve(to: CGPoint(x: 35.5, y: 39.8), control: CGPoint(x: 31.5, y: 37.8))
        case .wow: p.addEllipse(in: CGRect(x: 29.5, y: 36.2, width: 5, height: 6))
        }
        return p
    }
}

/// La bulle de Pépin : son conseil, ses boutons, ou une question d'humeur.
struct PepinBubble: View {
    let tip: Tip
    var onAction: (TipButton) -> Void
    var onMood: (Mood) -> Void
    var onClose: () -> Void
    @Environment(\.palette) private var pal

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(alignment: .top) {
                Text(tip.text)
                    .font(.callout)
                    .foregroundStyle(pal.ink)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Button(action: onClose) {
                    Image(systemName: "xmark").font(.caption.weight(.bold)).foregroundStyle(pal.muted)
                        .frame(width: 28, height: 28).background(Circle().fill(pal.hairline))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Fermer")
            }
            if tip.moodQuestion != nil { MoodPicker(selection: nil, onPick: onMood) }
            if !tip.buttons.isEmpty {
                FlowButtons(buttons: tip.buttons, onAction: onAction)
            }
        }
        .padding(16)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 20, y: 8)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Pépin")
    }
}

struct FlowButtons: View {
    let buttons: [TipButton]
    var onAction: (TipButton) -> Void
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { content }
            VStack(alignment: .leading, spacing: 8) { content }
        }
    }
    @ViewBuilder var content: some View {
        ForEach(Array(buttons.enumerated()), id: \.offset) { i, b in
            if i == 0 { Button(b.label) { onAction(b) }.buttonStyle(.borderedProminent).controlSize(.regular) }
            else { Button(b.label) { onAction(b) }.buttonStyle(.bordered).controlSize(.regular) }
        }
    }
}

/// Les cinq humeurs, de « Très dur » à « Lumineux ».
struct MoodPicker: View {
    var selection: Mood?
    var onPick: (Mood) -> Void
    @Environment(\.palette) private var pal
    var body: some View {
        HStack(spacing: 6) {
            ForEach(Mood.allCases) { m in
                Button { Haptics.tap(); onPick(m) } label: {
                    VStack(spacing: 5) {
                        Circle().fill(pal.mood(m)).frame(width: 18, height: 18)
                            .overlay(Circle().stroke(pal.ink, lineWidth: selection == m ? 2 : 0).padding(-3))
                        Text(m.label).font(.caption2.weight(selection == m ? .bold : .regular)).foregroundStyle(pal.ink)
                            .lineLimit(1).minimumScaleFactor(0.8)
                    }
                    .frame(maxWidth: .infinity, minHeight: 50)
                    .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(selection == m ? pal.mood(m).opacity(0.18) : pal.hairline.opacity(0.5)))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(m.label)
                .accessibilityAddTraits(selection == m ? .isSelected : [])
            }
        }
    }
}
