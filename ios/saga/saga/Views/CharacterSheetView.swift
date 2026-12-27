//
//  CharacterSheetView.swift
//  saga
//

import SwiftUI

/// La fiche d'un personnage, comme une page de livre : qui il est, ses liens, puis son passé. Une partie vide n'apparait pas.
struct CharacterSheetView: View {
    let character: KnownCharacter
    let content: SagaContent
    let position: String

    private var sheet: CharacterSheet { character.sheet }
    private var caste: SagaContent.SheetColor? { sheet.color.flatMap(content.color(named:)) }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                header

                VStack(alignment: .leading, spacing: 10) {
                    ForEach(sheet.facts, id: \.self) { Text($0) }
                }
                .font(.sheetText)
                .padding(.top, 20)

                if let death = sheet.death {
                    part("Mort") { Text(death).font(.sheetText) }
                }

                if !sheet.groups.isEmpty || !sheet.relations.isEmpty {
                    part("Liens") { links }
                }

                if hasPast {
                    part("Autrefois") { past }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 28)
            .padding(.top, 8)
            .padding(.bottom, 40)
        }
        .background(Color(.systemGroupedBackground))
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
                .accessibilityAddTraits(.isHeader)

            if !sheet.aliases.isEmpty {
                Text(sheet.aliases.map { "« \($0) »" }.joined(separator: ", "))
                    .font(.sheetText)
            }

            ForEach(sheet.titles, id: \.self) { Text($0).foregroundStyle(.secondary) }

            HStack {
                if let color = sheet.color {
                    Tag(text: color, color: Color(of: caste))
                }
                StatusTags(character: character)
            }
            .padding(.top, 6)
        }
    }

    /// Une partie de la fiche, sous un petit trait de la couleur de la caste.
    private func part(_ title: String, @ViewBuilder body: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Rectangle()
                .fill(Color(of: caste).contrasting(atLeast: 1.4))
                .frame(width: 48, height: 3)
                .accessibilityHidden(true)
            Text(title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .accessibilityAddTraits(.isHeader)
            body()
        }
        .padding(.top, 28)
    }

    // MARK: Liens

    private var links: some View {
        VStack(spacing: 0) {
            Group(subviews: linkRows) { rows in
                ForEach(rows) { row in
                    row
                    if row.id != rows.last?.id { Divider() }
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var linkRows: some View {
        ForEach(sheet.relations, id: \.self) { relationRow($0) }
        ForEach(content.inDisplayOrder(sheet.groups)) { group in
            NavigationLink(value: GroupLink(id: group.id)) {
                row(content.groupKind(of: group)?.fullLabel ?? "Groupe", opensPage: true) {
                    Text(group.name).font(.characterLink)
                }
            }
        }
    }

    /// Touche une personne pour ouvrir sa fiche, si le lecteur la connait déjà.
    @ViewBuilder
    private func relationRow(_ relation: CharacterSheet.Relation) -> some View {
        let related = content.character(id: relation.id, at: position)
        let row = row(SheetLabels.relation(relation.type, gender: related?.gender), opensPage: related != nil) {
            CharacterName(
                name: relation.name,
                caste: related?.sheet.color.flatMap(content.color(named:)),
                font: .characterLink
            )
            .strikethrough(relation.disproved == true)
        }
        if related != nil {
            NavigationLink(value: CharacterLink(id: relation.id)) { row }
        } else {
            row
        }
    }

    private func row(_ label: String, opensPage: Bool, @ViewBuilder value: () -> some View) -> some View {
        let label = Text(label).foregroundStyle(.secondary)
        let value = value()
        return HStack(spacing: 8) {
            // En grand texte, le nom passe sous son libellé.
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline) {
                    label
                    Spacer(minLength: 12)
                    value
                }
                VStack(alignment: .leading) {
                    label
                    value
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            if opensPage {
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.tertiary)
                    .accessibilityHidden(true)
            }
        }
        .padding(.vertical, 8)
        .frame(minHeight: 44)
        .contentShape(.rect)
        .accessibilityElement(children: .combine)
    }

    // MARK: Autrefois

    private var past: some View {
        FlowLayout {
            ForEach(sheet.formerNames + sheet.formerTitles, id: \.self) { Tag(text: $0, canWrap: true) }
            ForEach(sheet.formerRelations, id: \.self) { formerRelation($0) }
            ForEach(content.inDisplayOrder(sheet.formerGroups)) { group in
                let text = content.groupKind(of: group)?.fullLabel(withName: group.name) ?? group.name
                NavigationLink(value: GroupLink(id: group.id)) {
                    Tag(text: text, opensPage: true, canWrap: true)
                        .contentShape(.rect.inset(by: -6))
                }
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func formerRelation(_ relation: CharacterSheet.Relation) -> some View {
        let related = content.character(id: relation.id, at: position)
        let label = SheetLabels.relation(relation.type, gender: related?.gender)
        let tag = Tag(
            text: "\(label) : \(relation.name)",
            opensPage: related != nil,
            isStruck: relation.disproved == true,
            canWrap: true
        )
        if related != nil {
            NavigationLink(value: CharacterLink(id: relation.id)) { tag.contentShape(.rect.inset(by: -6)) }
        } else {
            tag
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
