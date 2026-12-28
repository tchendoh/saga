//
//  PositionLabView.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Le choix du chapitre dans un popover d'Apple, ouvert depuis l'ile. La position d'essai est à part : la vraie ne change pas.
struct PositionLabView: View {
    let content: SagaContent
    @State var position: String

    @State private var isOpen = false

    var body: some View {
        CardList {
            ForEach(content.characters(at: position).sortedByName()) {
                CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
            }
        }
        .toolbar {
            ToolbarItem(placement: .bottomBar) {
                island.popover(isPresented: $isOpen) {
                    panel
                        .frame(width: 340)
                        // Sans ceci, un iPhone en ferait un sheet.
                        .presentationCompactAdaptation(.popover)
                }
            }
        }
        .sensoryFeedback(.selection, trigger: position)
        .navigationTitle("Position")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var island: some View {
        HStack(spacing: 4) {
            Button { isOpen = true } label: {
                Text(content.sectionLabel(ofPosition: position))
                    .font(.body.weight(.semibold))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .lineLimit(1)
                    .frame(minHeight: 44)
                    .contentShape(.rect)
            }
            .accessibilityLabel(content.label(ofPosition: position))
            .accessibilityHint("Changer de position")

            if let next = content.section(after: position) {
                Button {
                    withAnimation { position = next }
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Passer à : \(content.label(ofPosition: next))")
            }
        }
        .buttonStyle(.plain)
        .padding(.leading, 18)
        .padding(.trailing, 2)
    }

    private var panel: some View {
        PositionPanel(content: content, current: position) { newPosition in
            position = newPosition
            isOpen = false
        } onCancel: {
            isOpen = false
        }
    }
}

/// Les commandes de `PositionPickerView`, sans sa liste ni sa barre, pour tenir dans un popover.
/// Une copie, le temps de l'essai : à réunir avec l'original si le popover est retenu.
private struct PositionPanel: View {
    let content: SagaContent
    let current: String
    let onChoose: (String) -> Void
    let onCancel: () -> Void

    @State private var selection: String

    private static let largeJump = 5

    init(content: SagaContent, current: String, onChoose: @escaping (String) -> Void, onCancel: @escaping () -> Void) {
        self.content = content
        self.current = current
        self.onChoose = onChoose
        self.onCancel = onCancel
        _selection = State(initialValue: current)
    }

    var body: some View {
        VStack(spacing: 16) {
            HStack {
                Text("Où êtes-vous rendu ?").font(.headline)
                Spacer()
                Button("Annuler", systemImage: "xmark", role: .cancel, action: onCancel)
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
                    .contentShape(.rect)
            }

            HStack {
                Text("Tome")
                Spacer()
                Picker("Tome", selection: book) {
                    ForEach(content.books) { Text($0.title).tag($0.id) }
                }
                .pickerStyle(.menu)
            }

            HStack {
                stepButton("Section précédente", systemImage: "minus", to: content.section(before: selection))
                Text(content.sectionLabel(ofPosition: selection))
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                stepButton("Section suivante", systemImage: "plus", to: content.section(after: selection))
            }

            if sections.count > 1 {
                Slider(value: sliderIndex, in: 0...Double(sections.count - 1)) { Text("Section") }
                    .accessibilityValue(content.sectionLabel(ofPosition: selection))
            }

            // Toujours la place de deux lignes, pour que le popover ne change pas de taille pendant qu'on glisse.
            Text(message)
                .font(.subheadline)
                .foregroundStyle(isLargeJump ? AnyShapeStyle(.orange) : AnyShapeStyle(.secondary))
                .lineLimit(2, reservesSpace: true)
                .minimumScaleFactor(0.8)
                .frame(maxWidth: .infinity, alignment: .leading)

            Button { onChoose(selection) } label: {
                Text(buttonTitle).frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .buttonBorderShape(.capsule)
            .controlSize(.large)
        }
        .padding(.horizontal, 22)
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    private func stepButton(_ title: String, systemImage: String, to position: String?) -> some View {
        Button {
            if let position { selection = position }
        } label: {
            Image(systemName: systemImage).frame(width: 24, height: 24)
        }
        .accessibilityLabel(title)
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .disabled(position == nil)
    }

    private var bookID: String { content.book(ofPosition: selection)?.id ?? "" }
    private var sections: [String] { content.sections(ofBook: bookID) }

    private var book: Binding<String> {
        Binding {
            bookID
        } set: { newBook in
            guard newBook != bookID, let first = content.sections(ofBook: newBook).first else { return }
            selection = first
        }
    }

    private var sliderIndex: Binding<Double> {
        Binding {
            Double(sections.firstIndex(of: selection) ?? 0)
        } set: { value in
            selection = sections[Int(value.rounded())]
        }
    }

    private var distance: Int { content.distance(from: current, to: selection) ?? 0 }
    private var isLargeJump: Bool { distance > Self.largeJump }

    private var message: String {
        if isLargeJump {
            return "Vous avancez de \(distance) chapitres. Saga montrera tout ce qui s'y passe."
        }
        if distance < 0 {
            let chapters = distance == -1 ? "1 chapitre" : "\(-distance) chapitres"
            return "Vous reculez de \(chapters). Ce qui vient après sera caché de nouveau."
        }
        return "Ce qui arrive dans ce chapitre restera caché jusqu'au suivant."
    }

    private var buttonTitle: String {
        if isLargeJump { return "Oui, je suis rendu là" }
        if distance > 0 { return "Continuer ici" }
        return distance < 0 ? "Revenir ici" : "Garder cette position"
    }
}
#endif
