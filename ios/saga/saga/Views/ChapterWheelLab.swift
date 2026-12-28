//
//  ChapterWheelLab.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Un essai : toucher l'ile fait entrer une roue par le bord droit. La position est à part : la vraie ne change pas.
struct ChapterWheelLab: View {
    let content: SagaContent
    @State var position: String

    /// La section sous le repère de la roue. Nil quand la roue est rangée.
    @State private var picked: String?

    var body: some View {
        CardList {
            ForEach(content.characters(at: position).sortedByName()) {
                CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
            }
        }
        .overlay {
            if picked != nil {
                // Toucher à côté range la roue, comme pour un menu.
                Color.clear
                    .contentShape(.rect)
                    .onTapGesture(perform: toggle)
                    .accessibilityHidden(true)
            }
        }
        .overlay(alignment: .bottomTrailing) {
            if picked != nil {
                ChapterWheel(labels: sections.map(content.sectionLabel(ofPosition:)), index: index)
                    .padding(.bottom, 24)
                    .transition(.move(edge: .trailing))
            }
        }
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                Button(action: toggle) {
                    ChapterLabel(content: content, position: picked ?? position)
                }
                .buttonStyle(.plain)
            }
        }
        .sensoryFeedback(.selection, trigger: picked ?? position)
        .navigationTitle("Roue des chapitres")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// La liste change seulement quand on range la roue : un geste trop long ne dévoile rien.
    private func toggle() {
        withAnimation {
            if let picked {
                position = picked
                self.picked = nil
            } else {
                picked = position
            }
        }
    }

    private var sections: [String] {
        content.sections(ofBook: content.book(ofPosition: position)?.id ?? "")
    }

    private var index: Binding<Int> {
        Binding {
            sections.firstIndex(of: picked ?? position) ?? 0
        } set: { newIndex in
            // La roue peut encore tourner pendant qu'elle se range : elle ne doit pas revenir.
            guard picked != nil, sections.indices.contains(newIndex) else { return }
            picked = sections[newIndex]
        }
    }
}

/// Une roue qui dépasse du bord droit : un cran par section. L'élan et le défilement sont ceux d'iOS, seul le dessin est à nous.
private struct ChapterWheel: View {
    let labels: [String]
    @Binding var index: Int

    @State private var scroll: ScrollPosition
    @State private var offset: CGFloat

    private static let radius: CGFloat = 120
    private static let visibleWidth: CGFloat = 68
    /// La distance entre deux crans, le long du bord : la roue suit exactement le doigt.
    private static let spacing: CGFloat = 15

    init(labels: [String], index: Binding<Int>) {
        self.labels = labels
        _index = index
        let start = CGFloat(index.wrappedValue) * Self.spacing
        _scroll = State(initialValue: ScrollPosition(y: start))
        _offset = State(initialValue: start)
    }

    var body: some View {
        ScrollView {
            // Rien à voir ici : le contenu ne sert qu'à défiler.
            Color.clear.frame(height: CGFloat(labels.count - 1) * Self.spacing + Self.radius * 2)
        }
        .scrollIndicators(.hidden)
        .scrollPosition($scroll)
        .scrollTargetBehavior(SnapToNotch(spacing: Self.spacing))
        .onScrollGeometryChange(for: CGFloat.self) { $0.contentOffset.y } action: { _, newOffset in
            offset = newOffset
            // Le rebond dépasse les bouts de la roue.
            index = min(max(Int((newOffset / Self.spacing).rounded()), 0), labels.count - 1)
        }
        .frame(width: Self.visibleWidth, height: Self.radius * 2)
        .background(alignment: .leading) {
            Canvas(renderer: drawNotches)
                .frame(width: Self.radius * 2, height: Self.radius * 2)
                .glassEffect(.regular, in: .circle)
                // Le reste du cercle est hors de l'écran.
                .fixedSize()
        }
        .accessibilityElement()
        .accessibilityLabel("Chapitre")
        .accessibilityValue(labels[index])
        .accessibilityAdjustableAction { direction in
            let next = direction == .increment ? index + 1 : index - 1
            if labels.indices.contains(next) { scroll.scrollTo(y: CGFloat(next) * Self.spacing) }
        }
    }

    private func drawNotches(in context: inout GraphicsContext, size: CGSize) {
        let center = CGPoint(x: Self.radius, y: Self.radius)

        func line(at angle: CGFloat, from outer: CGFloat, length: CGFloat) -> Path {
            func point(_ distance: CGFloat) -> CGPoint {
                CGPoint(x: center.x - distance * cos(angle), y: center.y + distance * sin(angle))
            }
            return Path { path in
                path.move(to: point(outer))
                path.addLine(to: point(outer - length))
            }
        }

        for notch in labels.indices {
            let angle = (CGFloat(notch) * Self.spacing - offset) / Self.radius
            guard abs(angle) < 1.2 else { continue }
            let isLong = notch.isMultiple(of: 5)
            context.stroke(
                line(at: angle, from: Self.radius - 8, length: isLong ? 20 : 12),
                with: .style(isLong ? .secondary : .tertiary),
                style: StrokeStyle(lineWidth: 2, lineCap: .round)
            )
        }
        // Le repère, qui ne bouge pas.
        context.stroke(
            line(at: 0, from: Self.radius - 6, length: 30),
            with: .style(.primary),
            style: StrokeStyle(lineWidth: 3, lineCap: .round)
        )
    }
}

/// S'arrête toujours sur un cran.
private struct SnapToNotch: ScrollTargetBehavior {
    let spacing: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.y = (target.rect.origin.y / spacing).rounded() * spacing
    }
}
#endif
