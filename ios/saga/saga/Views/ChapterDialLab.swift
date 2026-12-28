//
//  ChapterDialLab.swift
//  saga
//

#if DEBUG
import SwiftUI

/// La carte seule, dans le Lab. La position est à part : la vraie ne change pas.
struct ChapterDialSample: View {
    let content: SagaContent
    @State var position: String

    var body: some View {
        ChapterDial(content: content, position: $position)
            .sensoryFeedback(.selection, trigger: position)
    }
}

/// Le chapitre et la règle pour en changer, dans le tome en cours.
struct ChapterDial: View {
    let content: SagaContent
    @Binding var position: String

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 2) {
                    // Sans titre connu, « Prologue » ou « Chapitre 4 » en tient lieu.
                    Text(chapter?.title ?? content.sectionLabel(ofPosition: position))
                        .font(.characterName)
                        .minimumScaleFactor(0.7)
                    // Une ligne vide garde sa place : la règle ne doit pas bouger sous le pouce.
                    Text(chapter?.narrator ?? " ")
                        .font(.sheetText)
                        .foregroundStyle(.secondary)
                        // À l'écran, le nom seul suffit ; à l'oreille, non.
                        .accessibilityLabel(chapter?.narrator.map { "Raconté par \($0)" } ?? "")
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Text(content.chapterNumber(ofPosition: position).map(String.init) ?? " ")
                    .font(.system(.largeTitle, weight: .bold))
                    .monospacedDigit()
                    .accessibilityHidden(true)
            }
            .lineLimit(1)

            if sections.count > 1 {
                ChapterRuler(labels: sections.map(content.sectionLabel(ofPosition:)), index: index)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var chapter: SagaContent.Chapter? { content.chapterForPicking(at: position) }
    private var sections: [String] { content.sections(ofBook: content.book(ofPosition: position)?.id ?? "") }

    private var index: Binding<Int> {
        Binding { sections.firstIndex(of: position) ?? 0 } set: { newIndex in
            if sections.indices.contains(newIndex) { position = sections[newIndex] }
        }
    }
}

/// Une règle qu'on fait glisser sous un repère fixe : un cran par section. L'élan et le défilement sont ceux d'iOS.
private struct ChapterRuler: View {
    let labels: [String]
    @Binding var index: Int

    @State private var scroll: ScrollPosition

    private static let spacing: CGFloat = 12

    init(labels: [String], index: Binding<Int>) {
        self.labels = labels
        _index = index
        _scroll = State(initialValue: ScrollPosition(x: CGFloat(index.wrappedValue) * Self.spacing))
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView(.horizontal) {
                HStack(spacing: 0) {
                    ForEach(labels.indices, id: \.self) { tick in
                        Capsule()
                            .fill(tick.isMultiple(of: 5) ? .secondary : .quaternary)
                            .frame(width: 2, height: tick.isMultiple(of: 5) ? 24 : 14)
                            .frame(width: Self.spacing)
                    }
                }
                .frame(height: proxy.size.height)
                // Le premier et le dernier cran doivent pouvoir atteindre le centre.
                .padding(.horizontal, max(0, (proxy.size.width - Self.spacing) / 2))
            }
            .scrollIndicators(.hidden)
            .scrollPosition($scroll)
            .scrollTargetBehavior(SnapToTick(spacing: Self.spacing))
            .onScrollGeometryChange(for: Int.self) { geometry in
                Int((geometry.contentOffset.x / Self.spacing).rounded())
            } action: { _, tick in
                // Le rebond dépasse les bouts de la règle.
                index = min(max(tick, 0), labels.count - 1)
            }
        }
        .frame(height: 44)
        .mask {
            LinearGradient(colors: [.clear, .black, .black, .clear], startPoint: .leading, endPoint: .trailing)
        }
        .overlay {
            // La couleur d'UIKit : sur le verre, « primary » devient translucide.
            Capsule().fill(Color(uiColor: .label)).frame(width: 3, height: 36).allowsHitTesting(false)
        }
        .accessibilityElement()
        .accessibilityLabel("Section")
        .accessibilityValue(labels[index])
        .accessibilityAdjustableAction { direction in
            let next = direction == .increment ? index + 1 : index - 1
            if labels.indices.contains(next) { scroll.scrollTo(x: CGFloat(next) * Self.spacing) }
        }
    }
}

/// S'arrête toujours sur un cran.
private struct SnapToTick: ScrollTargetBehavior {
    let spacing: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.x = (target.rect.origin.x / spacing).rounded() * spacing
    }
}
#endif
