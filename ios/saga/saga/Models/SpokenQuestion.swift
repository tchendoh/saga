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

        let similar = soundAlikes(of: name, at: position)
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
}
