//
//  SpokenQuestion.swift
//  saga
//

import Foundation

/// Ce que l'app a compris d'une question parlée.
nonisolated enum SpokenAnswer: Equatable, Sendable {
    /// Un seul personnage possible : on ouvre sa fiche.
    case character(KnownCharacter)
    /// Le nom est incertain : au lecteur de choisir.
    case choices([KnownCharacter])
    /// La même réponse pour un nom inventé et pour un personnage à venir.
    case nobody
}

nonisolated extension SagaContent {
    /// « C'est qui, Sevro ? » : retrouve le personnage, même si la dictée a mal écrit son nom.
    /// On ne compare qu'aux noms connus à cette position : une hésitation ne trahit jamais la suite.
    func answer(toSpoken question: String, at position: String) -> SpokenAnswer {
        let name = SpokenQuestion.name(in: question)
        guard !name.isEmpty else { return .nobody }

        let exact = search(name, at: position).map(\.character)
        if exact.count == 1 { return .character(exact[0]) }
        if !exact.isEmpty { return .choices(exact) }

        // « Il est Ragnar » : la dictée a mal compris « Qui est », mais le nom est là.
        let endings = SpokenQuestion.endings(of: name)
        for ending in endings {
            let named = characters(at: position).filter { SpokenQuestion.isNamed(ending, in: $0.sheet.searchNames) }
            if named.count == 1 { return .character(named[0]) }
        }

        let similar = ([name] + endings).lazy
            .map { self.soundAlikes(of: $0, at: position) }
            .first { !$0.isEmpty } ?? []
        guard let best = similar.first else { return .nobody }
        if similar.count == 1, best.score >= SoundMatch.certain { return .character(best.character) }
        return .choices(similar.map(\.character))
    }
}

/// Les formules reconnues sans IA. Un nom dit seul fonctionne aussi.
nonisolated enum SpokenQuestion {
    static func name(in question: String) -> String {
        var text = question
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacing("’", with: "'")
            .replacing(#/[^a-z0-9' ]/#, with: " ")
            .replacing(#/ +/#, with: " ")
            .trimmingCharacters(in: .whitespaces)

        text = text.replacing(#/^(dis moi |dis )/#, with: "")
        text = text.replacing(#/^(c'est|ces|ses|s'est) qui( |$)|^qui (est|c'est|etait|sont)( |$)|^(montre|affiche|ouvre)( moi)? |^parle moi (de |d')/#, with: "")
        text = text.replacing(#/^(la )?fiche (de |du |d')/#, with: "")
        text = text.replacing(#/^(le |la |l')/#, with: "")
        text = text.replacing(#/ (deja|donc|encore)$/#, with: "")
        return text.trimmingCharacters(in: .whitespaces)
    }

    /// Ce qui reste en retirant les premiers mots un à un : « il est ragnar » donne « est ragnar », puis « ragnar ».
    static func endings(of name: String) -> [String] {
        let words = name.split(separator: " ")
        return words.indices.dropFirst()
            .map { words[$0...].joined(separator: " ") }
            // « Pax » a trois lettres ; un reste plus court, comme « au », ne désigne personne.
            .filter { $0.count >= 3 }
    }

    /// Vrai si chaque mot est un mot entier d'un même nom.
    static func isNamed(_ heard: String, in names: [String]) -> Bool {
        let heard = heard.split(separator: " ").map(String.init)
        return names.contains { name in
            let known = name.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
                .split { $0.isWhitespace || $0 == "-" }
                .map(String.init)
            return heard.allSatisfy(known.contains)
        }
    }
}
