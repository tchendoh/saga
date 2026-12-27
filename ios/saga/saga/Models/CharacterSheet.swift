//
//  CharacterSheet.swift
//  saga
//

import Foundation

/// La fiche d'un personnage telle que le lecteur la connait à un moment de l'histoire.
nonisolated struct CharacterSheet: Decodable, Equatable, Sendable {
    /// Position à partir de laquelle cette fiche est valide, par exemple « rr:c22 ».
    let from: String
    let name: String
    let previousNames: [String]
    let aliases: [String]
    let color: String?
    let roles: [String]
    let groups: [Group]
    let formerGroups: [Group]
    let titles: [String]
    let formerTitles: [String]
    let relations: [Relation]
    let formerRelations: [Relation]
    let facts: [String]
    let death: String?
    /// Noms connus dans toutes les éditions, en minuscules et sans accents.
    let searchNames: [String]

    private enum CodingKeys: String, CodingKey {
        case from, name, previousNames, aliases, color, roles, groups, formerGroups, titles, formerTitles
        case relations, formerRelations, facts, death, searchNames
    }

    // Le fichier omet les listes vides : elles redeviennent [] ici, plutôt que des optionnels partout.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)

        func list<Item: Decodable>(_ key: CodingKeys) throws -> [Item] {
            try container.decodeIfPresent([Item].self, forKey: key) ?? []
        }

        from = try container.decode(String.self, forKey: .from)
        name = try container.decode(String.self, forKey: .name)
        previousNames = try list(.previousNames)
        aliases = try list(.aliases)
        color = try container.decodeIfPresent(String.self, forKey: .color)
        roles = try list(.roles)
        groups = try list(.groups)
        formerGroups = try list(.formerGroups)
        titles = try list(.titles)
        formerTitles = try list(.formerTitles)
        relations = try list(.relations)
        formerRelations = try list(.formerRelations)
        facts = try list(.facts)
        death = try container.decodeIfPresent(String.self, forKey: .death)
        searchNames = try list(.searchNames)
    }
}

nonisolated extension CharacterSheet {
    var isNarrator: Bool { roles.contains("narrator") }

    /// Les anciens noms à montrer. « Sevro » n'en est pas un pour « Sevro au Barca » : on a seulement appris la suite.
    var formerNames: [String] {
        previousNames.filter { !name.hasPrefix("\($0) ") }
    }
}

extension CharacterSheet {
    nonisolated struct Group: Decodable, Hashable, Identifiable, Sendable {
        /// Pour ouvrir la page du groupe. Ne jamais l'afficher.
        let id: String
        let name: String
        /// L'id de sa sorte : voir `SagaContent.groupKind(of:)` pour le libellé.
        let kind: String
    }

    nonisolated struct Relation: Decodable, Hashable, Sendable {
        /// spouse, parent, child, sibling, mentor ou student.
        let type: String
        /// Pour ouvrir la fiche liée. Ne jamais l'afficher : il peut trahir un nom à venir.
        let id: String
        let name: String
        /// Vrai si l'histoire a révélé que ce lien était faux. Absent du fichier quand il ne l'est pas.
        let disproved: Bool?
    }
}
