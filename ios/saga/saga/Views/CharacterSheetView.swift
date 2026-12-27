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
        .overlay { if let caste { ScreenFrame(color: Color(of: caste), finish: caste.finish) } }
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
/// Le métal et le verre noir ont des reflets qui suivent l'inclinaison du téléphone, les autres castes sont mates.
private struct ScreenFrame: View {
    let color: Color
    let finish: SagaContent.SheetColor.Finish?

    @State private var tilt = Tilt()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.colorScheme) private var colorScheme

    /// Ce qu'on en voit, en points.
    private static let width: CGFloat = 6

    var body: some View {
        ZStack {
            switch finish {
            case .metal:
                // Une arête sombre à l'intérieur, puis des reflets francs qui tournent autour de l'écran.
                ring(dark(0.45))
                // Le dégradé est dessiné une seule fois : seule sa rotation change, derrière un anneau fixe.
                RotatingGradient(gradient: polish, tilt: tilt)
                    .mask { ring(.black, width: Self.width - 0.75) }
            case .glass:
                // L'ombre déborde sur la page et glisse à l'inverse des éclats. Sur fond noir, elle devient une brume froide.
                RotatingGradient(gradient: smoke, tilt: tilt, speed: -1.6)
                    .mask { ring(.black, width: 20).blur(radius: 14) }
                // Une arête claire, pour que le verre noir se détache aussi d'un fond noir.
                ring(dark(0.45))
                RotatingGradient(gradient: glints, tilt: tilt)
                    .mask { ring(.black, width: Self.width - 0.75) }
            case nil:
                ring(color.contrasting(atLeast: 1.4))
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: reduceMotion) {
            if finish != nil, !reduceMotion { await tilt.follow() }
        }
    }

    /// Le trait est centré sur le bord de l'écran : on n'en voit que la moitié, d'où l'épaisseur doublée.
    private func ring(_ style: some ShapeStyle, width: CGFloat = Self.width) -> some View {
        ConcentricRectangle().stroke(style, lineWidth: width * 2)
    }

    private var polish: AngularGradient {
        AngularGradient(
            stops: [
                .init(color: color, location: 0),
                .init(color: dark(0.25), location: 0.1),
                .init(color: light(0.75), location: 0.17),
                .init(color: color, location: 0.24),
                .init(color: dark(0.2), location: 0.4),
                .init(color: light(0.4), location: 0.5),
                .init(color: dark(0.25), location: 0.6),
                .init(color: light(0.8), location: 0.68),
                .init(color: color, location: 0.76),
                .init(color: dark(0.15), location: 0.9),
                .init(color: color, location: 1),
            ],
            center: .center
        )
    }

    /// Du verre noir : presque partout sombre, avec quelques éclats froids et étroits.
    private var glints: AngularGradient {
        let black = dark(0.9)
        return AngularGradient(
            stops: [
                .init(color: black, location: 0),
                .init(color: dark(0.7), location: 0.09),
                .init(color: light(0.5), location: 0.13),
                .init(color: black, location: 0.145),
                .init(color: black, location: 0.33),
                .init(color: dark(0.5), location: 0.39),
                .init(color: black, location: 0.4),
                .init(color: black, location: 0.56),
                .init(color: dark(0.6), location: 0.6),
                .init(color: light(0.7), location: 0.645),
                .init(color: black, location: 0.66),
                .init(color: dark(0.65), location: 0.84),
                .init(color: black, location: 0.86),
                .init(color: black, location: 1),
            ],
            center: .center
        )
    }

    /// Des masses d'ombre inégales, séparées par des trouées.
    private var smoke: AngularGradient {
        let shade = colorScheme == .dark ? color : .black
        let strength = colorScheme == .dark ? 0.55 : 0.6
        let amounts = [0.2, 1, 0.35, 0.05, 0.7, 1, 0.15, 0.5, 0.9, 0.1, 0.2]
        return AngularGradient(colors: amounts.map { shade.opacity($0 * strength) }, center: .center)
    }

    private func light(_ amount: Double) -> Color { color.mix(with: .white, by: amount) }
    private func dark(_ amount: Double) -> Color { color.mix(with: .black, by: amount) }
}

/// À part, pour que le reste du contour ne soit pas recalculé à chaque mouvement.
private struct RotatingGradient: View {
    let gradient: AngularGradient
    let tilt: Tilt
    var speed = 1.0

    var body: some View {
        GeometryReader { geometry in
            // Assez grand pour couvrir les coins de l'écran, peu importe l'angle.
            let side = hypot(geometry.size.width, geometry.size.height)
            Rectangle()
                .fill(gradient)
                .frame(width: side, height: side)
                .rotationEffect(.degrees(tilt.degrees * speed))
                .position(x: geometry.size.width / 2, y: geometry.size.height / 2)
        }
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
