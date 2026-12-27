//
//  NameTestView.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Pour régler `SoundMatch` : on écrit ce qu'iOS aurait entendu, et on voit ce que l'app en ferait.
/// Absent de la version publiée.
struct NameTestView: View {
    let content: SagaContent
    let position: String

    @State private var heard = ""
    @FocusState private var isWriting: Bool

    private var name: String { SpokenQuestion.name(in: heard) }

    var body: some View {
        List {
            Section("Ce qu'iOS a entendu") {
                TextField("Un nom ou une question", text: $heard)
                    .focused($isWriting)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            if !name.isEmpty {
                Section("Ce que l'app ferait") {
                    verdict
                    LabeledContent("Nom retenu", value: name)
                    LabeledContent("Au son", value: SoundMatch.sound(name))
                }

                Section {
                    ForEach(content.soundScores(of: name, at: position).prefix(8), id: \.character.id) { match in
                        scoreRow(match.character, score: match.score)
                    }
                } header: {
                    Text("Ressemblance")
                } footer: {
                    Text("Vert : assez proche pour ouvrir la fiche. Orange : à confirmer. Gris : écarté.")
                }
            }
        }
        .onAppear { isWriting = true }
        .navigationTitle("Test des noms")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { PositionToolbarItem(label: content.label(ofPosition: position)) }
    }

    @ViewBuilder private var verdict: some View {
        switch content.answer(toSpoken: heard, at: position) {
        case .character(let character):
            LabeledContent("Ouvre", value: character.sheet.name)
        case .choices(let characters):
            LabeledContent("Demande") {
                VStack(alignment: .trailing) {
                    ForEach(characters) { Text($0.sheet.name) }
                }
            }
        case .nobody:
            Text("Aucun personnage connu à ce nom")
        }
    }

    private func scoreRow(_ character: KnownCharacter, score: Double) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            LabeledContent(character.sheet.name) {
                Text(score, format: .percent.precision(.fractionLength(0))).monospacedDigit()
            }
            ProgressView(value: score).tint(tint(for: score))
        }
        .accessibilityElement(children: .combine)
    }

    private func tint(for score: Double) -> Color {
        if score >= SoundMatch.certain { return .green }
        return score >= SoundMatch.possible ? .orange : .gray
    }
}

/// La position du lecteur, puisque les noms testés en dépendent.
private struct PositionToolbarItem: ToolbarContent {
    let label: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .topBarTrailing) {
            Text(label)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .fixedSize()
        }
        .sharedBackgroundVisibility(.hidden)
    }
}
#endif
