//
//  CharacterListView.swift
//  saga
//

import SwiftUI

/// Les personnages déjà rencontrés, en ordre alphabétique, et la recherche.
struct CharacterListView: View {
    let content: SagaContent
    let position: String
    let onChangePosition: (String) -> Void
    let onOpen: (KnownCharacter) -> Void

    @State private var isChoosingPosition = false
    @State private var isListening = false
    @State private var query = ""

    private var isSearching: Bool { !query.trimmingCharacters(in: .whitespaces).isEmpty }

    var body: some View {
        let results = isSearching ? content.search(query, at: position) : []
        let similar = isSearching && results.isEmpty ? similarCharacters : []

        List {
            if isSearching {
                ForEach(results) { result in
                    link(to: result.character, detail: result.otherName.map { "Aussi : \($0)" })
                }
                if !similar.isEmpty {
                    Section("Noms proches") {
                        ForEach(similar) { link(to: $0) }
                    }
                }
            } else {
                Section { positionRow }
                ForEach(letters, id: \.letter) { group in
                    Section(group.letter) {
                        ForEach(group.characters) { link(to: $0) }
                    }
                }
            }
        }
        .overlay {
            // La même réponse pour un nom inventé et pour un personnage à venir.
            if isSearching && results.isEmpty && similar.isEmpty {
                ContentUnavailableView(
                    "Aucun personnage connu à ce nom",
                    systemImage: "magnifyingglass",
                    description: Text("Position : \(content.label(ofPosition: position))")
                )
            }
        }
        .navigationTitle("Personnages")
        .searchable(text: $query, prompt: "Nom ou surnom")
        .autocorrectionDisabled()
        .toolbar {
            DefaultToolbarItem(kind: .search, placement: .bottomBar)
            ToolbarSpacer(.fixed, placement: .bottomBar)
            ToolbarItem(placement: .bottomBar) {
                Button("Parler", systemImage: "microphone") { isListening = true }
            }
        }
        .sheet(isPresented: $isListening) {
            VoiceQuestionView(content: content, position: position) { character in
                isListening = false
                onOpen(character)
            }
        }
        #if DEBUG
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                NavigationLink {
                    NameTestView(content: content, position: position)
                } label: {
                    Label("Test des noms", systemImage: "ladybug")
                }
            }
        }
        #endif
        .sheet(isPresented: $isChoosingPosition) {
            NavigationStack {
                PositionPickerView(content: content, current: position) { newPosition in
                    onChangePosition(newPosition)
                    isChoosingPosition = false
                }
            }
            // On peut l'agrandir, pour les grandes tailles de texte.
            .presentationDetents([.medium, .large])
        }
    }

    /// Pour un nom mal écrit. Trop court, il ressemblerait à n'importe quoi.
    private var similarCharacters: [KnownCharacter] {
        let name = query.trimmingCharacters(in: .whitespaces)
        return name.count < 4 ? [] : content.soundAlikes(of: name, at: position).map(\.character)
    }

    /// Où est rendu le lecteur, et le geste le plus fréquent : passer à la section suivante.
    private var positionRow: some View {
        HStack {
            Button {
                isChoosingPosition = true
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    Text(content.book(ofPosition: position)?.title ?? "")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Text(content.sectionLabel(ofPosition: position))
                        .font(.headline)
                        .foregroundStyle(.primary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
            .accessibilityHint("Changer de position")

            if let next = content.section(after: position) {
                Button {
                    onChangePosition(next)
                } label: {
                    HStack(spacing: 4) {
                        Text(nextLabel(next))
                        Image(systemName: "arrow.right")
                    }
                }
                .buttonStyle(.bordered)
                .accessibilityLabel("Passer à : \(content.label(ofPosition: next))")
            }
        }
    }

    /// Le tome suivant s'annonce par son titre, puisque « Prologue » ne dirait pas lequel.
    private func nextLabel(_ next: String) -> String {
        let book = content.book(ofPosition: next)
        if let book, book.id != content.book(ofPosition: position)?.id { return book.title }
        return content.sectionLabel(ofPosition: next)
    }

    private var letters: [(letter: String, characters: [KnownCharacter])] {
        let groups = Dictionary(grouping: content.characters(at: position).sortedByName()) {
            $0.sheet.name.prefix(1).folding(options: .diacriticInsensitive, locale: nil).uppercased()
        }
        return groups.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    private func link(to character: KnownCharacter, detail: String? = nil) -> some View {
        NavigationLink(value: CharacterLink(id: character.id)) {
            CharacterRow(
                character: character,
                color: character.sheet.color.flatMap(content.color(named:)),
                detail: detail ?? character.sheet.facts.last
            )
        }
    }
}

/// Une ligne : la caste, le nom, puis la dernière chose apprise ou ce qui a fait trouver le personnage.
struct CharacterRow: View {
    let character: KnownCharacter
    let color: SagaContent.SheetColor?
    let detail: String?

    var body: some View {
        HStack(spacing: 12) {
            CasteSwatch(color: color)
            VStack(alignment: .leading, spacing: 2) {
                Text(character.sheet.name)
                if let detail {
                    Text(detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
            }
            if character.sheet.death != nil {
                Spacer()
                Text(SheetLabels.dead(gender: character.gender))
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

/// La position du lecteur, toujours visible : rien à l'écran ne va plus loin.
struct PositionToolbarItem: ToolbarContent {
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
