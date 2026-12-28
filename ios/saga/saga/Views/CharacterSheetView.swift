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
/// Le métal éclaire la page et le verre noir l'assombrit, selon l'inclinaison du téléphone. Les autres castes sont mates.
private struct ScreenFrame: View {
    let color: Color
    let finish: SagaContent.SheetColor.Finish?

    @State private var tilt = Tilt()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.self) private var environment

    /// Ce qu'on en voit, en points.
    private static let width: CGFloat = 6

    var body: some View {
        ZStack {
            switch finish {
            case .polished:
                // Des rayons sur la page, comme le soleil qui rebondit sur une montre. Ils glissent à l'inverse des reflets.
                RotatingGradient(gradient: rays, tilt: tilt, speed: -1.3)
                    .mask { ring(.black, width: 34).blur(radius: 14) }
                // Une arête sombre à l'intérieur, puis des reflets francs qui tournent autour de l'écran.
                ring(dark(0.45))
                // Le dégradé est dessiné une seule fois : seule sa rotation change, derrière un anneau fixe.
                RotatingGradient(gradient: polish, tilt: tilt)
                    .mask { ring(.black, width: Self.width - 0.75) }
            case .satin:
                // Une lueur sans trait net, qui bouge lentement, comme le reflet d'une braise.
                RotatingGradient(gradient: glow, tilt: tilt, speed: -0.7)
                    .mask { ring(.black, width: 20).blur(radius: 14) }
                ring(dark(0.45))
                RotatingGradient(gradient: brushed, tilt: tilt, speed: 0.7)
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

    /// Des traits de lumière inégaux, transparents entre eux.
    private var rays: AngularGradient {
        // Où, quelle demi-largeur, quelle force.
        let beams = [
            (0.06, 0.012, 0.8), (0.1, 0.006, 0.5), (0.135, 0.02, 0.95), (0.3, 0.008, 0.6), (0.36, 0.018, 0.85),
            (0.52, 0.01, 0.7), (0.57, 0.022, 1), (0.61, 0.006, 0.5), (0.8, 0.014, 0.8), (0.86, 0.008, 0.6),
        ]
        let shade = visible(color)
        return AngularGradient(
            stops: beams.flatMap { location, halfWidth, strength in
                [
                    .init(color: shade.opacity(0), location: location - halfWidth),
                    .init(color: shade.opacity(strength * 0.8), location: location),
                    .init(color: shade.opacity(0), location: location + halfWidth),
                ]
            },
            center: .center
        )
    }

    private var glow: AngularGradient {
        let amounts = [0.25, 0.8, 0.45, 0.2, 0.6, 1, 0.4, 0.3, 0.75, 0.35, 0.25]
        // Un peu plus vive que le métal : le cuivre tire vers la braise.
        let shade = visible(color.vivid(by: 1.6, in: environment))
        return AngularGradient(colors: amounts.map { shade.opacity($0 * 0.6) }, center: .center)
    }

    /// Un métal satiné : de larges reflets, sans arête.
    private var brushed: AngularGradient {
        AngularGradient(colors: [dark(0.3), light(0.35), dark(0.35), light(0.4), dark(0.3)], center: .center)
    }

    /// Assez foncée pour se voir sur une page claire.
    private func visible(_ light: Color) -> Color {
        Color(light.contrasting(atLeast: 2).resolve(in: environment))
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
        let isDark = environment.colorScheme == .dark
        let shade = isDark ? color : .black
        let strength = isDark ? 0.55 : 0.6
        let amounts = [0.2, 1, 0.35, 0.05, 0.7, 1, 0.15, 0.5, 0.9, 0.1, 0.2]
        return AngularGradient(colors: amounts.map { shade.opacity($0 * strength) }, center: .center)
    }

    private func light(_ amount: Double) -> Color { color.mix(with: .white, by: amount) }
    private func dark(_ amount: Double) -> Color { color.mix(with: .black, by: amount) }
}

private extension Color {
    /// Éloigne la couleur de son gris. Un argent, presque neutre, change à peine.
    func vivid(by amount: Float, in environment: EnvironmentValues) -> Color {
        let resolved = resolve(in: environment)
        let gray = (resolved.red + resolved.green + resolved.blue) / 3
        func push(_ channel: Float) -> Double { Double(min(max(gray + (channel - gray) * amount, 0), 1)) }
        return Color(red: push(resolved.red), green: push(resolved.green), blue: push(resolved.blue))
    }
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
