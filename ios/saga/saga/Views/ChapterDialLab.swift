//
//  ChapterDialLab.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Un essai du choix du chapitre. La position est à part : la vraie ne change pas.
struct ChapterDialSample: View {
    enum Control { case ruler, slider }

    let content: SagaContent
    let control: Control
    @State var position: String

    var body: some View {
        VStack(spacing: 10) {
            Picker("Tome", selection: book) {
                ForEach(content.books) { Text($0.title).tag($0.id) }
            }
            .pickerStyle(.menu)
            .labelsHidden()
            .tint(.secondary)

            Text(content.sectionLabel(ofPosition: position))
                .font(.title2.weight(.semibold))
                .monospacedDigit()

            if sections.count > 1 {
                switch control {
                case .ruler:
                    ChapterRuler(labels: sections.map(content.sectionLabel(ofPosition:)), index: index)
                        // Un autre tome a d'autres crans : on repart d'une règle neuve.
                        .id(bookID)
                case .slider:
                    // Avec un pas, iOS dessine lui-même les crans.
                    Slider(value: sliderValue, in: 0...Double(sections.count - 1), step: 1) { Text("Section") }
                        .tint(.primary)
                        .accessibilityValue(content.sectionLabel(ofPosition: position))
                }
            }
        }
        .frame(maxWidth: .infinity)
        .sensoryFeedback(.selection, trigger: position)
    }

    private var bookID: String { content.book(ofPosition: position)?.id ?? "" }
    private var sections: [String] { content.sections(ofBook: bookID) }

    private var book: Binding<String> {
        Binding { bookID } set: { newBook in
            guard newBook != bookID, let first = content.sections(ofBook: newBook).first else { return }
            position = first
        }
    }

    private var index: Binding<Int> {
        Binding { sections.firstIndex(of: position) ?? 0 } set: { newIndex in
            if sections.indices.contains(newIndex) { position = sections[newIndex] }
        }
    }

    private var sliderValue: Binding<Double> {
        Binding { Double(index.wrappedValue) } set: { index.wrappedValue = Int($0.rounded()) }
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
            Capsule().fill(.primary).frame(width: 3, height: 36).allowsHitTesting(false)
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
