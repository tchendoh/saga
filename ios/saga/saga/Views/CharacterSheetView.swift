//
//  CharacterSheetView.swift
//  saga
//

import SwiftUI

/// La fiche d'un personnage : qui il est, ses liens, puis son passé. Une section vide n'apparait pas.
struct CharacterSheetView: View {
    let character: KnownCharacter
    let content: SagaContent
    let position: String

    private var sheet: CharacterSheet { character.sheet }

    var body: some View {
        List {
            Section {
                ForEach(sheet.facts, id: \.self) { Text($0) }
            } header: {
                header
            }

            if let death = sheet.death {
                Section("Mort") { Text(death) }
            }

            if !sheet.groups.isEmpty || !sheet.relations.isEmpty {
                Section("Liens") {
                    ForEach(sheet.relations, id: \.self) { relationRow($0) }
                    ForEach(content.inDisplayOrder(sheet.groups)) { groupRow($0) }
                }
            }

            if hasPast {
                Section("Autrefois") {
                    ForEach(sheet.formerNames, id: \.self) { LabeledContent("Nom", value: $0) }
                    ForEach(sheet.formerTitles, id: \.self) { LabeledContent("Titre", value: $0) }
                    ForEach(sheet.formerRelations, id: \.self) { relationRow($0) }
                    ForEach(content.inDisplayOrder(sheet.formerGroups)) { groupRow($0) }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            // Toujours visible : la fiche ne va pas plus loin que cette position.
            ToolbarItem(placement: .topBarTrailing) {
                Text(content.label(ofPosition: position))
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .fixedSize()
            }
            .sharedBackgroundVisibility(.hidden)
        }
    }

    private var hasPast: Bool {
        !(sheet.formerNames.isEmpty && sheet.formerTitles.isEmpty
            && sheet.formerRelations.isEmpty && sheet.formerGroups.isEmpty)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(sheet.name)
                .font(.title.bold())
                .foregroundStyle(.primary)
                .accessibilityAddTraits(.isHeader)

            ForEach(sheet.titles, id: \.self) { Text($0) }

            if !sheet.aliases.isEmpty {
                Text(sheet.aliases.joined(separator: ", "))
            }

            HStack {
                if let color = sheet.color {
                    Tag(text: color, tint: content.hex(ofColor: color).flatMap(Color.init(hex:)) ?? .gray)
                }
                if sheet.death != nil {
                    Tag(text: SheetLabels.dead(gender: character.gender), tint: .gray)
                }
            }
            .padding(.top, 6)
        }
        .font(.body)
        .foregroundStyle(.secondary)
        .textCase(nil)
        .padding(.bottom, 12)
    }

    /// Touche une personne pour ouvrir sa fiche, si le lecteur la connait déjà.
    @ViewBuilder
    private func relationRow(_ relation: CharacterSheet.Relation) -> some View {
        let related = content.character(id: relation.id, at: position)
        let row = LabeledContent(SheetLabels.relation(relation.type, gender: related?.gender)) {
            Text(relation.name).strikethrough(relation.disproved == true)
        }
        if related != nil {
            NavigationLink(value: CharacterLink(id: relation.id)) { row }
        } else {
            row
        }
    }

    private func groupRow(_ group: CharacterSheet.Group) -> some View {
        LabeledContent {
            Text(group.name)
        } label: {
            let kind = content.groupKind(of: group)
            Text(kind?.label ?? "Groupe")
            if let context = kind?.context { Text(context) }
        }
    }
}

/// Ce qu'on touche pour ouvrir une autre fiche.
struct CharacterLink: Hashable {
    let id: String
}

/// Une pastille : la couleur d'une caste, ou un décès.
private struct Tag: View {
    let text: String
    let tint: Color

    var body: some View {
        Text(text)
            .font(.subheadline)
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(tint.opacity(0.35), in: .rect(cornerRadius: 8))
    }
}

nonisolated private extension Color {
    /// « #d4a72c », tel qu'écrit dans le fichier de la saga.
    init?(hex: String) {
        guard hex.count == 7, hex.first == "#", let value = Int(hex.dropFirst(), radix: 16) else { return nil }
        self.init(
            red: Double(value >> 16 & 0xFF) / 255,
            green: Double(value >> 8 & 0xFF) / 255,
            blue: Double(value & 0xFF) / 255
        )
    }
}
