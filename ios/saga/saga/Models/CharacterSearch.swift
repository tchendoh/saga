//
//  CharacterSearch.swift
//  saga
//

import Foundation

/// Un personnage trouvé, et l'autre nom qui l'a fait trouver s'il y a lieu.
nonisolated struct SearchResult: Identifiable, Equatable, Sendable {
    let character: KnownCharacter
    /// « Mustang », quand la recherche ne correspond pas au nom affiché.
    let otherName: String?

    var id: String { character.id }
}

nonisolated extension SagaContent {
    /// Cherche parmi les seuls personnages déjà rencontrés, et les seuls noms que le lecteur leur connait.
    /// Un personnage à venir et un nom inventé donnent donc la même réponse : rien.
    ///
    /// Les personnages dont le prénom correspond passent en premier.
    func search(_ query: String, at position: String) -> [SearchResult] {
        let words = SearchText.words(query)
        guard !words.isEmpty else { return [] }

        let results = characters(at: position).sortedByName().compactMap { character -> SearchResult? in
            let sheet = character.sheet
            if SearchText.matches(words, sheet.name) {
                return SearchResult(character: character, otherName: nil)
            }
            // `searchNames` couvre aussi les noms de l'autre édition, que la fiche n'affiche pas.
            guard sheet.searchNames.contains(where: { SearchText.matches(words, $0) }) else { return nil }
            let shown = sheet.aliases + sheet.titles + sheet.previousNames + sheet.formerTitles
            return SearchResult(character: character, otherName: shown.first { SearchText.matches(words, $0) })
        }

        let byFirstName = { (result: SearchResult) in
            SearchText.words(result.character.sheet.name).first?.hasPrefix(words[0]) == true
        }
        return results.filter(byFirstName) + results.filter { !byFirstName($0) }
    }
}

nonisolated extension [KnownCharacter] {
    /// En ordre alphabétique du nom affiché, donc du prénom.
    func sortedByName() -> [KnownCharacter] {
        sorted { $0.sheet.name.localizedStandardCompare($1.sheet.name) == .orderedAscending }
    }
}

private nonisolated enum SearchText {
    /// Chaque mot cherché doit commencer un mot du nom : « sev bar » trouve « Sevro au Barca ».
    static func matches(_ searched: [String], _ name: String) -> Bool {
        let known = words(name)
        return searched.allSatisfy { word in known.contains { $0.hasPrefix(word) } }
    }

    /// En minuscules, sans accents, coupé aux espaces et aux traits d'union.
    static func words(_ text: String) -> [String] {
        text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacing("’", with: "'")
            .split { $0.isWhitespace || $0 == "-" }
            .map(String.init)
    }
}
