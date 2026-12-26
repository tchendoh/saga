//
//  SoundMatch.swift
//  saga
//

import Foundation

nonisolated extension SagaContent {
    /// Les personnages connus dont un nom ressemble à celui-ci, le plus proche en premier.
    /// On ne compare qu'aux noms connus à cette position : un nom proche ne trahit jamais la suite.
    func soundAlikes(of name: String, at position: String) -> [(character: KnownCharacter, score: Double)] {
        let candidates = soundScores(of: name, at: position).filter { $0.score >= SoundMatch.possible }
        guard let best = candidates.first else { return [] }
        return Array(candidates.prefix { best.score - $0.score < SoundMatch.margin }.prefix(SoundMatch.maximumChoices))
    }

    /// Tous les personnages connus et leur ressemblance avec ce nom, de 0 à 1, la meilleure en premier.
    func soundScores(of name: String, at position: String) -> [(character: KnownCharacter, score: Double)] {
        characters(at: position)
            .map { (character: $0, score: SoundMatch.bestScore(of: name, among: $0.sheet.searchNames)) }
            .sorted { $0.score > $1.score }
    }
}

/// Compare deux noms par le son, pour rattraper « Daronne » quand le lecteur a dit « Darrow ».
nonisolated enum SoundMatch {
    /// Sous ce score, les deux noms n'ont rien à voir.
    static let possible = 0.55
    /// À partir de ce score, et sans rival proche, on ouvre la fiche sans demander.
    static let certain = 0.75
    /// Deux noms séparés de moins que ça sont trop proches pour choisir à la place du lecteur.
    static let margin = 0.12
    static let maximumChoices = 3

    /// Le nom au complet, ou un seul de ses mots, puisqu'on dit rarement « Cassius au Bellona ».
    static func bestScore(of heard: String, among names: [String]) -> Double {
        let heard = sound(heard)
        return names.map { name in
            let whole = similarity(heard, sound(name))
            let words = name.split { $0.isWhitespace || $0 == "-" }
                .filter { $0.count > 2 }
                .map { similarity(heard, sound(String($0))) * 0.95 }
            return max(whole, words.max() ?? 0)
        }.max() ?? 0
    }

    /// Une écriture simplifiée où des lettres de même son deviennent identiques.
    static func sound(_ text: String) -> String {
        var sound = text
            .folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
            .replacing(#/[^a-z ]/#, with: "")
            // Muets à la fin d'un mot en français : « renard » pour « Ragnar ».
            .replacing(#/[dt]$/#, with: "")
        for (letters, simpler) in [
            ("eau", "o"), ("ou", "u"), ("au", "o"), ("ow", "o"), ("ph", "f"), ("th", "t"), ("ck", "k"),
            ("qu", "k"), ("ch", "c"), ("y", "i"), ("c", "k"), ("z", "s"), ("h", ""),
        ] {
            sound = sound.replacing(letters, with: simpler)
        }
        // Une lettre double sonne comme une seule.
        return sound.reduce(into: "") { result, letter in
            if result.last != letter { result.append(letter) }
        }
    }

    /// 1 pour deux textes identiques, 0 quand tout est à changer (distance de Levenshtein).
    static func similarity(_ first: String, _ second: String) -> Double {
        let first = Array(first), second = Array(second)
        guard !first.isEmpty, !second.isEmpty else { return 0 }
        var row = Array(0...second.count)
        for i in 1...first.count {
            var diagonal = row[0]
            row[0] = i
            for j in 1...second.count {
                let replaced = diagonal + (first[i - 1] == second[j - 1] ? 0 : 1)
                diagonal = row[j]
                row[j] = min(replaced, row[j] + 1, row[j - 1] + 1)
            }
        }
        return 1 - Double(row[second.count]) / Double(max(first.count, second.count))
    }
}
