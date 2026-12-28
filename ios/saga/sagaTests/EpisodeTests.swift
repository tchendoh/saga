//
//  EpisodeTests.swift
//  sagaTests
//

import Foundation
import Testing
@testable import saga

/// Une série télé : la position est le dernier épisode vu.
struct EpisodeTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled("game-of-thrones-tv.fr-en")
    }

    @Test("Une saison est une suite d'épisodes")
    func episodesOfASeason() {
        #expect(content.sections.count == 73)
        #expect(content.sections(ofBook: "s07") == (1...7).map { "s07e0\($0)" })
        #expect(content.book(ofPosition: "s01e10")?.title == "Saison 1")
    }

    @Test("La position est lisible", arguments: [
        ("s01e03", "Saison 1, épisode 3", 3), ("s01e10", "Saison 1, épisode 10", 10),
    ])
    func positionLabel(position: String, label: String, number: Int) {
        #expect(content.label(ofPosition: position) == label)
        #expect(content.sectionNumber(ofPosition: position) == number)
        // Le numéro est déjà affiché à côté.
        #expect(content.sectionHeading(ofPosition: position) == "Épisode")
    }

    @Test("On passe d'une saison à l'autre")
    func acrossSeasons() {
        #expect(content.section(after: "s01e10") == "s02e01")
        #expect(content.section(before: "s01e01") == nil)
        #expect(content.section(after: "s08e06") == nil)
    }

    @Test("Un personnage apparait avec son épisode, sa maison aussi")
    func knownFromTheirEpisode() throws {
        let jon = try #require(content.character(id: "jon-snow", at: "s01e01"))
        #expect(jon.isNew)
        let house = try #require(jon.sheet.groups.first)
        #expect(content.groupKind(of: house)?.fullLabel(withName: house.name) == "Maison : Stark")
        #expect(content.characters(at: "s01e01").count < content.characters(at: "s01e10").count)
    }

    @Test("Revenir à une saison ramène à l'épisode où on l'a laissée")
    func returningToASeason() throws {
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let bookmarks = Bookmarks(content: content, defaults: defaults)
        #expect(bookmarks.position(inBook: "s02", leaving: "s01e04") == "s02e01")
        #expect(bookmarks.position(inBook: "s01", leaving: "s02e01") == "s01e04")
    }
}

struct SagaChoiceTests {
    @Test("Les deux sagas sont livrées, par ordre alphabétique")
    func bundledSagas() {
        #expect(SagaContent.allBundled().map(\.short) == ["GOT", "RR"])
    }
}
