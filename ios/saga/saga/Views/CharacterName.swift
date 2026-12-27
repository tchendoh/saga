//
//  CharacterName.swift
//  saga
//

import CoreText
import SwiftUI

/// Le nom d'un personnage, en Alegreya. La particule de sa caste (« au », « of ») est en italique et en prend la couleur.
struct CharacterName: View {
    let name: String
    let caste: SagaContent.SheetColor?
    var font = Font.characterName

    var body: some View {
        text.font(font)
    }

    private var text: Text {
        guard let particle = caste?.particle, let range = name.range(of: " \(particle) ") else { return Text(name) }
        let styled = Text(particle).italic().foregroundStyle(Color(of: caste).contrasting(atLeast: 4.5))
        return Text("\(name[..<range.lowerBound]) \(styled) \(name[range.upperBound...])")
    }
}

extension Font {
    /// Dans une liste. Alegreya est dessinée petite : 23 points équivalent aux 20 d'un `title3`.
    static let characterName = custom("Alegreya", size: 23, relativeTo: .title3).weight(.bold)
    /// En haut d'une fiche.
    static let characterTitle = custom("Alegreya", size: 34, relativeTo: .title).weight(.bold)
    /// Dans les liens d'une fiche.
    static let characterLink = custom("Alegreya", size: 20, relativeTo: .body).weight(.bold)
    /// Le texte d'une fiche.
    static let sheetText = custom("Alegreya", size: 20, relativeTo: .body)
}

nonisolated enum AppFonts {
    /// À appeler au lancement : sans ça, iOS ne trouve pas les polices livrées avec l'app.
    static func register() {
        for url in Bundle.main.urls(forResourcesWithExtension: "ttf", subdirectory: nil) ?? [] {
            CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
        }
    }
}
