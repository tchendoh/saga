//
//  SagaContentTests.swift
//  sagaTests
//

import Foundation
import Testing
@testable import saga

/// La règle, sur Paul (inventé) : il apparait au chapitre 2 et on apprend son vrai nom au chapitre 4.
struct VersionRuleTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent(json: Data("""
        {
          "release": 1, "series": "test", "title": "Test", "medium": "books", "group_kinds": [], "language": "fr", "edition": "en",
          "books": [{ "id": "t", "title": "Test" }],
          "positions": ["t", "t:c1", "t:c2", "t:c3", "t:c4", "t:c10"],
          "characters": [{ "id": "paul", "versions": [
            { "from": "t:c2", "name": "Paul", "search_names": ["paul"] },
            { "from": "t:c4", "name": "Paul le Grand", "previous_names": ["Paul"] }
          ]}]
        }
        """.utf8))
    }

    @Test("La dernière fiche atteinte est la bonne", arguments: [
        ("t:c1", nil), ("t:c2", "Paul"), ("t:c3", "Paul"), ("t:c4", "Paul le Grand"), ("t:c10", "Paul le Grand"),
    ])
    func lastReachedSheet(position: String, name: String?) {
        #expect(content.character(id: "paul", at: position)?.sheet.name == name)
        #expect(content.characters(at: position).map(\.sheet.name) == [name].compactMap { $0 })
    }

    @Test("Un personnage est nouveau seulement là où il apparait")
    func newOnlyOnArrival() {
        #expect(content.character(id: "paul", at: "t:c2")?.isNew == true)
        #expect(content.character(id: "paul", at: "t:c3")?.isNew == false)
        #expect(content.character(id: "paul", at: "t:c4")?.isNew == false)
    }

    @Test("Une position inconnue ne montre rien")
    func unknownPosition() {
        #expect(content.characters(at: "t:c99").isEmpty)
        #expect(content.character(id: "paul", at: "") == nil)
    }

    @Test("Les listes omises dans le fichier sont vides")
    func missingLists() {
        #expect(content.character(id: "paul", at: "t:c2")?.sheet.groups == [])
    }
}

/// Le vrai fichier livré avec l'app.
struct RedRisingTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    @Test func sevroFollowsTheReader() throws {
        #expect(content.character(id: "sevro", at: "rr:c10") == nil)

        let arrival = try #require(content.character(id: "sevro", at: "rr:c16"))
        #expect(arrival.isNew)
        #expect(arrival.sheet.groups.isEmpty)

        let later = try #require(content.character(id: "sevro", at: "rr:c30"))
        #expect(later.sheet.name == "Sevro")
        #expect(later.sheet.groups == [.init(id: "mars", name: "Mars", kind: "school-house")])
    }

    @Test("Après l'Institut, Mars devient une ancienne appartenance")
    func instituteHouseBelongsToThePast() throws {
        let sevro = try #require(content.character(id: "sevro", at: "gs:p"))
        #expect(sevro.sheet.groups.map(\.name) == ["Barca"])

        let mars = try #require(sevro.sheet.formerGroups.first)
        #expect(mars.name == "Mars")
        #expect(content.groupKind(of: mars) == .init(id: "school-house", label: "Maison", context: "À l'Institut"))
    }

    @Test("Chaque groupe a une sorte déclarée")
    func everyGroupHasAKind() throws {
        let last = try #require(content.positions.last)
        for character in content.characters(at: last) {
            for group in character.sheet.groups + character.sheet.formerGroups {
                #expect(content.groupKind(of: group) != nil)
            }
        }
    }

    @Test func relationOpensTheOtherSheet() throws {
        let darrow = try #require(content.character(id: "darrow", at: "rr:c1"))
        let spouse = try #require(darrow.sheet.relations.first)
        #expect(content.character(id: spouse.id, at: "rr:c1")?.sheet.name == spouse.name)
    }

    @Test("Aucune fiche ne vient d'après la position du lecteur")
    func nothingFromTheFuture() {
        let order = Dictionary(uniqueKeysWithValues: content.positions.enumerated().map { ($1, $0) })
        for (index, position) in content.positions.enumerated() {
            for character in content.characters(at: position) {
                #expect(order[character.sheet.from, default: .max] <= index)
            }
        }
    }
}
