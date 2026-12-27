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
    private var caste: SagaContent.SheetColor? { sheet.color.flatMap(content.color(named:)) }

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
        .toolbar { PositionToolbarItem(label: content.label(ofPosition: position)) }
        .overlay { if let caste { ScreenFrame(color: Color(of: caste)) } }
    }

    private var hasPast: Bool {
        !(sheet.formerNames.isEmpty && sheet.formerTitles.isEmpty
            && sheet.formerRelations.isEmpty && sheet.formerGroups.isEmpty)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            CharacterName(name: sheet.name, caste: caste, font: .characterTitle)
                .foregroundStyle(Color.primary)
                .accessibilityAddTraits(.isHeader)

            ForEach(sheet.titles, id: \.self) { Text($0) }

            if !sheet.aliases.isEmpty {
                Text(sheet.aliases.joined(separator: ", "))
            }

            HStack {
                if let color = sheet.color {
                    Tag(text: color, color: Color(of: caste))
                }
                StatusTags(character: character)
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
        NavigationLink(value: GroupLink(id: group.id)) {
            LabeledContent {
                Text(group.name)
            } label: {
                let kind = content.groupKind(of: group)
                Text(kind?.label ?? "Groupe")
                if let context = kind?.context { Text(context) }
            }
        }
    }
}

/// Un contour au bord de l'écran, qui suit la courbe des coins de chaque appareil.
private struct ScreenFrame: View {
    let color: Color

    var body: some View {
        // Le trait est centré sur le bord de l'écran : on n'en voit que la moitié, soit 6 points.
        ConcentricRectangle()
            .stroke(color.contrasting(atLeast: 1.4), lineWidth: 12)
            .ignoresSafeArea()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Ce qu'on touche pour ouvrir une autre fiche.
///
/// `visit` rend chaque lien unique. Sinon, iOS grise la ligne d'une page déjà ouverte plus haut :
/// dans Mars, Antonia aurait l'air sélectionnée quand on arrive de sa fiche.
struct CharacterLink: Hashable {
    let id: String
    private let visit = UUID()
}
