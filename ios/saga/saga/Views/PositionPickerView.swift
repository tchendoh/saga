//
//  PositionPickerView.swift
//  saga
//

import SwiftUI

/// « Où êtes-vous rendu ? » : le tome, puis la section en cours.
struct PositionPickerView: View {
    let content: SagaContent
    /// Nil la première fois : le lecteur n'a encore rien dit.
    let current: String?
    let onChoose: (String) -> Void

    @State private var selection: String
    @Environment(\.dismiss) private var dismiss

    /// Au-delà, un saut en avant est peut-être une erreur : on prévient avant de montrer la suite.
    private static let largeJump = 5

    init(content: SagaContent, current: String?, onChoose: @escaping (String) -> Void) {
        self.content = content
        self.current = current
        self.onChoose = onChoose
        _selection = State(initialValue: current ?? content.sections.first ?? "")
    }

    var body: some View {
        List {
            Section {
                Picker(content.medium.bookName, selection: book) {
                    ForEach(content.books) { Text($0.title).tag($0.id) }
                }
                // Un menu : on change rarement de tome, et une touche accidentelle ne doit rien changer.
                .pickerStyle(.menu)
            }

            Section {
                sectionControls
            } header: {
                Text(content.medium == .tv ? "Dernier épisode vu" : "En cours")
            } footer: {
                Text(message)
                    .font(.subheadline)
                    .foregroundStyle(isLargeJump ? Color.orange : Color.secondary)
            }
        }
        .listSectionSpacing(.compact)
        .contentMargins(.top, 8, for: .scrollContent)
        .navigationTitle("Où êtes-vous rendu ?")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if current != nil {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Annuler", systemImage: "xmark", role: .cancel) { dismiss() }
                }
            }
        }
        .safeAreaInset(edge: .bottom) {
            Button {
                onChoose(selection)
            } label: {
                Text(buttonTitle).frame(maxWidth: .infinity)
            }
            .buttonStyle(.glassProminent)
            .controlSize(.large)
            .padding()
        }
    }

    private var sectionControls: some View {
        VStack(spacing: 12) {
            HStack {
                stepButton("Section précédente", systemImage: "minus", to: content.section(before: selection))
                Text(content.sectionLabel(ofPosition: selection))
                    .font(.title2.weight(.semibold))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity)
                stepButton("Section suivante", systemImage: "plus", to: content.section(after: selection))
            }

            // Pour s'approcher ; les boutons servent à viser juste.
            if sections.count > 1 {
                Slider(value: sliderIndex, in: 0...Double(sections.count - 1)) { Text("Section") }
                    .accessibilityValue(content.sectionLabel(ofPosition: selection))
            }
        }
        .padding(.vertical, 6)
    }

    private func stepButton(_ title: String, systemImage: String, to position: String?) -> some View {
        Button {
            if let position { selection = position }
        } label: {
            // « − » est moins haut que « + » : un cadre commun garde les deux boutons de la même taille.
            Image(systemName: systemImage).frame(width: 24, height: 24)
        }
        .accessibilityLabel(title)
        .buttonStyle(.bordered)
        .buttonBorderShape(.circle)
        .controlSize(.large)
        .disabled(position == nil)
    }

    // MARK: - Sélection

    private var bookID: String { content.book(ofPosition: selection)?.id ?? "" }
    private var sections: [String] { content.sections(ofBook: bookID) }

    /// Changer de tome ramène à son début, le choix le plus prudent.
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

    // MARK: - Ce que le choix va changer

    private var distance: Int { current.flatMap { content.distance(from: $0, to: selection) } ?? 0 }
    private var isLargeJump: Bool { distance > Self.largeJump }

    private var sectionName: String { content.medium.sectionName.lowercased() }

    private var message: String {
        if isLargeJump {
            return "Vous avancez de \(distance) \(sectionName)s. Saga montrera tout ce qui s'y passe."
        }
        if distance < 0 {
            let sections = distance == -1 ? "1 \(sectionName)" : "\(-distance) \(sectionName)s"
            return "Vous reculez de \(sections). Ce qui vient après sera caché de nouveau."
        }
        if content.medium == .tv { return "Saga montre ce qui arrive jusqu'à la fin de cet épisode." }
        return "Ce qui arrive dans ce chapitre restera caché jusqu'au suivant."
    }

    private var buttonTitle: String {
        if current == nil { return "Commencer ici" }
        if isLargeJump { return "Oui, je suis rendu là" }
        if distance > 0 { return "Continuer ici" }
        return distance < 0 ? "Revenir ici" : "Garder cette position"
    }
}
