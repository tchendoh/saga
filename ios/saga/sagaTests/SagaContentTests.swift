//
//  SagaContentTests.swift
//  sagaTests
//

import Foundation
import SwiftUI
import Testing
@testable import saga

/// La règle, sur Paul (inventé) : il apparait au chapitre 2 et on apprend son vrai nom au chapitre 4.
struct VersionRuleTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent(json: Data("""
        {
          "release": 1, "series": "test", "title": "Test", "medium": "books", "group_kinds": [], "colors": [], "language": "fr", "edition": "en",
          "books": [{ "id": "t", "title": "Test", "short": "T" }],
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

    @Test("Un fichier sans titres de chapitres se lit quand même")
    func missingChapters() {
        #expect(content.chapterForPicking(at: "t:c1") == nil)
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

    @Test("Une section annonce son titre et son narrateur")
    func chapterTitlesAndNarrators() {
        #expect(content.chapterForPicking(at: "gs:c21") == .init(title: "Stains", narrator: "Darrow"))
        #expect(content.chapterForPicking(at: "ig:c4") == .init(title: nil, narrator: "Lyria"))
        #expect(content.chapterForPicking(at: "lb:c1") == nil)
    }

    @Test("Après l'Institut, Mars devient une ancienne appartenance")
    func instituteHouseBelongsToThePast() throws {
        let sevro = try #require(content.character(id: "sevro", at: "gs:p"))
        #expect(sevro.sheet.groups.map(\.name) == ["Barca"])

        let mars = try #require(sevro.sheet.formerGroups.first)
        #expect(mars.name == "Mars")
        #expect(content.groupKind(of: mars)?.label == "Maison")
        #expect(content.groupKind(of: mars)?.context == "À l'Institut")
    }

    @Test("La maison passe avant l'allégeance, comme déclaré par la saga")
    func groupsInDisplayOrder() throws {
        let darrow = try #require(content.character(id: "darrow", at: "gs:c20"))
        #expect(content.inDisplayOrder(darrow.sheet.groups).map(\.kind) == ["family", "faction"])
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

    @Test("La position est lisible", arguments: [
        ("gs", "Golden Son"), ("gs:p", "Golden Son, prologue"), ("gs:c20", "Golden Son, chapitre 20"),
        ("ig:mercury", "Iron Gold, ouverture"), ("inconnu", ""),
    ])
    func positionLabel(position: String, label: String) {
        #expect(content.label(ofPosition: position) == label)
    }

    @Test("Un nom complété n'est pas un ancien nom, un vrai changement en est un")
    func formerNames() throws {
        let sevro = try #require(content.character(id: "sevro", at: "gs:c20"))
        #expect(sevro.sheet.previousNames == ["Sevro"])
        #expect(sevro.sheet.formerNames.isEmpty)

        let adrius = try #require(content.character(id: "adrius", at: "gs:c20"))
        #expect(adrius.sheet.formerNames == ["The Jackal"])
    }

    @Test("Un libellé s'accorde au personnage lié", arguments: [
        ("spouse", "m", "Mari"), ("spouse", "f", "Épouse"), ("spouse", nil, "Mariage"), ("sibling", "f", "Sœur"),
    ])
    func relationLabel(type: String, gender: String?, label: String) {
        #expect(SheetLabels.relation(type, gender: gender) == label)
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

/// La recherche, dans le vrai fichier.
struct SearchTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    private func names(_ query: String, at position: String = "gs:c20") -> [String] {
        content.search(query, at: position).map(\.character.sheet.name)
    }

    @Test("Le début d'un mot suffit, sans égard aux accents ni aux majuscules", arguments: [
        "sevro", "SEVRO", "Sévro", "sev bar", "goblin", " sevro ",
    ])
    func findsSevro(query: String) {
        #expect(names(query) == ["Sevro au Barca"])
    }

    @Test("Le milieu d'un mot ne compte pas")
    func matchesOnlyWordStarts() {
        #expect(names("eo") == ["Eo of Lykos"])
    }

    @Test("Un surnom explique pourquoi le personnage est trouvé")
    func otherNameIsShown() throws {
        let mustang = try #require(content.search("must", at: "gs:c20").first)
        #expect(mustang.character.sheet.name == "Virginia au Augustus")
        #expect(mustang.otherName == "Mustang")
        #expect(content.search("virginia", at: "gs:c20").first?.otherName == nil)
    }

    @Test("Le prénom passe avant le nom de famille")
    func firstNameComesFirst() throws {
        let found = names("ju")
        let lastFirstName = try #require(found.lastIndex { $0.hasPrefix("Ju") })
        let firstFamilyName = try #require(found.firstIndex { !$0.hasPrefix("Ju") })
        #expect(lastFirstName < firstFamilyName)
    }

    @Test("Un personnage à venir et un nom inventé donnent la même réponse")
    func nothingFromTheFuture() {
        #expect(names("sevro", at: "rr:c10") == names("zorblax", at: "rr:c10"))
        #expect(names("").isEmpty && names("  ").isEmpty)
        // Virginia n'a pas encore de nom : son surnom seul la trouve.
        #expect(names("augustus virginia", at: "rr:c25").isEmpty)
    }
}

/// Avancer et reculer dans la saga.
struct ReadingPositionTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    @Test("Un tome commence par son ouverture, puis son prologue")
    func sectionsInReadingOrder() {
        #expect(Array(content.sections(ofBook: "da").prefix(3)) == ["da:sovereign", "da:p", "da:c1"])
        #expect(content.sections(ofBook: "rr").count == 45)
    }

    @Test("On passe d'un tome à l'autre, sans s'arrêter au tome seul")
    func stepsAcrossBooks() {
        #expect(content.section(after: "gs:c20") == "gs:c21")
        #expect(content.section(after: "rr:c44") == "gs:p")
        #expect(content.section(before: "gs:p") == "rr:c44")
        #expect(content.section(before: "rr:p") == nil)
        #expect(content.section(after: content.positions.last ?? "") == nil)
    }

    @Test func distanceIsSigned() {
        #expect(content.distance(from: "gs:c20", to: "gs:c25") == 5)
        #expect(content.distance(from: "gs:p", to: "rr:c43") == -2)
        #expect(content.distance(from: "gs", to: "gs:c1") == nil)
    }
}

/// Rapprocher un nom mal écrit d'un personnage connu.
struct SoundMatchTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    private func names(like name: String, at position: String) -> [String] {
        content.soundAlikes(of: name, at: position).map(\.character.sheet.name)
    }

    @Test("Une faute d'orthographe retrouve le personnage", arguments: [
        ("efreim", "Ephraim"), ("sevrau", "Sevro"), ("lisandre", "Lysander"), ("cassious", "Cassius"),
    ])
    func misspelledNames(name: String, expected: String) {
        #expect(names(like: name, at: "da:c57").first?.hasPrefix(expected) == true)
    }

    @Test("Un nom proche d'un personnage à venir ne le trahit pas")
    func futureCharacterStaysHidden() {
        #expect(!names(like: "efreim", at: "gs:c21").contains { $0.hasPrefix("Ephraim") })
        #expect(names(like: "gandalf", at: "da:c57").isEmpty)
    }
}

/// Les pages des groupes.
struct KnownGroupTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    @Test("Pendant l'Institut, les membres de Mars sont actuels ; ensuite, ils sont anciens")
    func marsBecomesThePast() throws {
        let during = try #require(content.group(id: "mars", at: "rr:c30"))
        #expect(during.members.contains { $0.id == "sevro" })
        #expect(during.formerMembers.isEmpty)

        let after = try #require(content.group(id: "mars", at: "gs:c21"))
        #expect(after.members.isEmpty)
        #expect(after.formerMembers.count == 13)
    }

    @Test("Un groupe reste inconnu tant qu'on n'en connait aucun membre")
    func unknownGroup() {
        #expect(content.group(id: "mars", at: "rr:c1") == nil)
        #expect(content.group(id: "inconnu", at: "gs:c21") == nil)
        #expect(content.groups(ofKind: "side", at: "rr:c1").isEmpty)
    }

    @Test("Les groupes les plus nombreux passent en premier")
    func largestFirst() {
        #expect(content.groups(ofKind: "family", at: "gs:c21").first?.group.name == "Bellona")
        #expect(content.groups(ofKind: "school-house", at: "gs:c21").map(\.group.name) == ["Mars", "Minerva", "Pluto", "Diana"])
    }

    @Test func kindsHaveAFullLabel() {
        #expect(content.groupKind(id: "school-house")?.fullLabel == "Maison, à l'Institut")
        #expect(content.groupKind(id: "side")?.fullLabel == "Camp")
    }
}

/// Retrouver un personnage dont la dictée a mal écrit le nom.
struct SpokenQuestionTests {
    let content: SagaContent

    init() throws {
        content = try SagaContent.bundled()
    }

    /// Le nom du personnage ouvert, ou les noms proposés.
    private func names(for question: String, at position: String = "gs:c51") -> [String] {
        switch content.answer(toSpoken: question, at: position) {
        case .character(let character): [character.sheet.name]
        case .choices(let characters): characters.map(\.sheet.name)
        case .nobody: []
        }
    }

    @Test("Les formules reconnues", arguments: [
        "C'est qui, Sevro ?", "Qui est Sevro ?", "Montre-moi la fiche de Sevro", "Parle-moi de Sevro.", "Sevro", "C’est qui Sevro déjà ?",
    ])
    func phrases(question: String) {
        #expect(SpokenQuestion.name(in: question) == "sevro")
    }

    /// De vraies erreurs de la dictée d'Apple en français du Canada.
    @Test("Une erreur de dictée propose le bon personnage", arguments: [
        ("C'est qui Sevran?", "Sevro au Barca"),
        ("Montre-moi la fiche de mustang", "Virginia au Augustus"),
        ("C'est qui Cathy Bellona?", "Cassius au Bellona"),
        ("Parle-moi de Daronne", "Darrow au Andromedus"),
        ("C'est qui danser", "Dancer"),
        ("Qui est renard", "Ragnar Volarus"),
        ("C'est qui Victor ou Julien?", "Victra au Julii"),
    ])
    func misheardNames(question: String, expected: String) {
        #expect(names(for: question).first == expected)
    }

    /// Le début de la question se perd souvent à l'ouverture du micro.
    @Test("Un début mal compris n'empêche pas de trouver le nom", arguments: [
        ("Il est Ragnar", "Ragnar Volarus"), ("Et renard", "Ragnar Volarus"), ("Elle est Mustang", "Virginia au Augustus"),
    ])
    func misheardOpenings(question: String, expected: String) {
        #expect(names(for: question).first == expected)
        #expect(content.answer(toSpoken: "Il est Ragnar", at: "rr:c5") == .nobody)
        #expect(content.answer(toSpoken: "Il est Gandalf", at: "gs:c51") == .nobody)
    }

    @Test func opensOnlyWhenTheNameIsClear() {
        guard case .character = content.answer(toSpoken: "C'est qui Sevro ?", at: "gs:c51") else {
            Issue.record("Un nom exact doit ouvrir la fiche")
            return
        }
        guard case .choices = content.answer(toSpoken: "moustache", at: "gs:c51") else {
            Issue.record("Un nom approchant doit être confirmé")
            return
        }
    }

    @Test("Un personnage à venir reçoit la même réponse qu'un nom inventé")
    func futureCharacterStaysUnknown() {
        #expect(content.answer(toSpoken: "C'est qui Ragnar ?", at: "rr:c5") == .nobody)
        #expect(content.answer(toSpoken: "C'est qui Gandalf ?", at: "rr:c5") == .nobody)
        #expect(content.answer(toSpoken: "C'est qui ?", at: "gs:c51") == .nobody)
    }
}

/// Les couleurs des castes doivent rester visibles sur une carte, en clair comme en sombre.
struct CasteColorTests {
    @Test(arguments: [(ColorScheme.light, 1.0), (.dark, 0.0116)])
    func everyCasteIsLegible(scheme: ColorScheme, card: Double) throws {
        var environment = EnvironmentValues()
        environment.colorScheme = scheme
        for color in try SagaContent.bundled().colors {
            for minimum in [1.4, 4.5] {
                let shown = Color(of: color).contrasting(atLeast: minimum).resolve(in: environment)
                #expect(ContrastingStyle.contrast(shown.luminance, card) >= minimum, "\(color.name)")
            }
        }
    }
}

/// Sans la police, iOS la remplace en silence : seul un test le remarque.
struct AppFontTests {
    @Test func alegreyaIsAvailable() {
        AppFonts.register()
        let names = UIFont.fontNames(forFamilyName: "Alegreya")
        #expect(names.contains("Alegreya-Regular"))
        #expect(names.contains("Alegreya-Italic"))
    }
}
