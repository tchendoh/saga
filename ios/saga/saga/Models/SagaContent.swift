//
//  SagaContent.swift
//  saga
//

import Foundation

/// Une saga complète, lue dans un fichier produit par `mcp-server/export_app.py`.
///
/// Elle contient toute l'histoire, y compris la suite. Les fiches brutes sont donc privées :
/// le reste de l'app passe par `characters(at:)` et `character(id:at:)`, qui exigent une position.
nonisolated struct SagaContent: Decodable, Sendable {
    let series: String
    let title: String
    /// Deux ou trois lettres : « RR », « GOT ».
    let short: String
    let medium: Medium
    let release: Int
    let books: [Book]
    /// Toutes les positions, dans l'ordre de lecture.
    let positions: [String]
    /// Les sortes de groupes de cette saga, dans l'ordre d'affichage. L'app n'en connait aucune d'avance.
    let groupKinds: [GroupKind]

    /// Les couleurs des castes de cette saga, nommées comme dans les fiches.
    let colors: [SheetColor]

    private let characters: [StoredCharacter]
    /// Absent d'un fichier qui n'annonce ni titres ni narrateurs.
    private let chapters: [String: Chapter]?

    enum Medium: String, Decodable, Sendable {
        case books, tv
    }

    struct GroupKind: Decodable, Identifiable, Equatable, Sendable {
        let id: String
        /// « Maison », « Camp »…
        let label: String
        /// « Maisons » : le titre de la page qui les liste.
        let plural: String
        /// Ce que c'est, en général.
        let description: String?
        /// Le cadre de ces appartenances, par exemple « À l'Institut ».
        let context: String?

        /// « Maison, à l'Institut ».
        var fullLabel: String { label + contextSuffix }

        /// « Maison : Mars, à l'Institut ».
        func fullLabel(withName name: String) -> String { "\(label) : \(name)\(contextSuffix)" }

        private var contextSuffix: String {
            guard let context else { return "" }
            return ", \(context.prefix(1).lowercased())\(context.dropFirst())"
        }
    }

    struct SheetColor: Decodable, Equatable, Sendable {
        let name: String
        /// Par exemple « #d4a72c ».
        let hex: String
        /// La matière que la caste évoque. Absente du fichier quand elle est mate.
        let finish: Finish?
        /// « au » pour les Golds : le mot qui annonce la caste dans un nom. Absent si elle n'en a pas.
        let particle: String?

        enum Finish: String, Decodable, Sendable {
            /// Un métal poli, comme l'or.
            case polished
            /// Un métal satiné, aux reflets plus doux.
            case satin
            /// Un verre noir, comme l'obsidienne.
            case glass

            var isMetal: Bool { self != .glass }
        }
    }

    struct Book: Decodable, Identifiable, Sendable {
        let id: String
        let title: String
        /// Deux ou trois lettres : « GS », « S2 ».
        let short: String
    }

    /// Ce que le livre annonce en tête d'une section. Nil : on ne le connait pas.
    struct Chapter: Decodable, Equatable, Sendable {
        let title: String?
        let narrator: String?
    }

    /// Un personnage et toutes ses fiches, de la première à la dernière.
    private struct StoredCharacter: Decodable, Sendable {
        let id: String
        let gender: String?
        let versions: [CharacterSheet]
    }
}

/// Un personnage que le lecteur a déjà rencontré, avec ce qu'il en sait.
nonisolated struct KnownCharacter: Identifiable, Equatable, Sendable {
    /// Constant d'une version à l'autre. Ne jamais l'afficher : il peut trahir un nom à venir.
    let id: String
    let gender: String?
    let sheet: CharacterSheet
    /// Vrai si le personnage apparait à la position même du lecteur.
    let isNew: Bool
}

nonisolated extension SagaContent {
    /// Les personnages déjà rencontrés. Vide si la position n'existe pas.
    func characters(at position: String) -> [KnownCharacter] {
        guard let reached = reachedPositions(at: position) else { return [] }
        return characters.compactMap { known($0, reached: reached, position: position) }
    }

    /// Un personnage, ou nil si le lecteur ne le connait pas encore (ou s'il n'existe pas).
    func character(id: String, at position: String) -> KnownCharacter? {
        guard let reached = reachedPositions(at: position),
              let character = characters.first(where: { $0.id == id }) else { return nil }
        return known(character, reached: reached, position: position)
    }

    /// Le titre et le narrateur d'une section, même à venir. Pour le choix de la position seulement :
    /// ailleurs, un titre plus loin que le lecteur serait un divulgâcheur.
    func chapterForPicking(at position: String) -> Chapter? {
        chapters?[position]
    }

    /// La sorte d'un groupe, avec son libellé et son contexte.
    func groupKind(of group: CharacterSheet.Group) -> GroupKind? {
        groupKinds.first { $0.id == group.kind }
    }

    /// Les groupes d'une fiche, dans l'ordre d'affichage déclaré par la saga.
    func inDisplayOrder(_ groups: [CharacterSheet.Group]) -> [CharacterSheet.Group] {
        groupKinds.flatMap { kind in groups.filter { $0.kind == kind.id } }
    }

    /// La teinte d'une couleur nommée dans une fiche.
    func color(named name: String) -> SheetColor? {
        colors.first { $0.name == name }
    }

    /// Les positions que le lecteur a atteintes, la sienne comprise.
    private func reachedPositions(at position: String) -> Set<String>? {
        guard let index = positions.firstIndex(of: position) else { return nil }
        return Set(positions[...index])
    }

    /// La règle de Saga : la bonne fiche est la dernière dont le point de départ est atteint.
    private func known(_ character: StoredCharacter, reached: Set<String>, position: String) -> KnownCharacter? {
        guard let sheet = character.versions.last(where: { reached.contains($0.from) }) else { return nil }
        return KnownCharacter(
            id: character.id,
            gender: character.gender,
            sheet: sheet,
            isNew: character.versions.first?.from == position
        )
    }
}

nonisolated extension SagaContent {
    init(json: Data) throws {
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        self = try decoder.decode(SagaContent.self, from: json)
    }

    /// Le fichier livré avec l'app.
    static func bundled(_ name: String = "red-rising.fr-en") throws -> SagaContent {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json") else {
            throw CocoaError(.fileNoSuchFile)
        }
        return try SagaContent(json: Data(contentsOf: url))
    }

    /// Toutes les sagas livrées avec l'app, par ordre alphabétique. Un fichier illisible n'empêche pas d'ouvrir les autres.
    static func allBundled() -> [SagaContent] {
        let files = Bundle.main.urls(forResourcesWithExtension: "json", subdirectory: nil) ?? []
        return files
            .compactMap { try? SagaContent(json: Data(contentsOf: $0)) }
            .sorted { $0.title.localizedStandardCompare($1.title) == .orderedAscending }
    }
}
