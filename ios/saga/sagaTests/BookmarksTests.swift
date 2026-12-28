//
//  BookmarksTests.swift
//  sagaTests
//

import Foundation
import Testing
@testable import saga

struct BookmarksTests {
    let bookmarks: Bookmarks

    init() throws {
        // Des réglages à part et vides : ceux de l'app ne changent pas.
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        bookmarks = Bookmarks(content: try SagaContent.bundled(), defaults: defaults)
    }

    @Test("Un tome jamais ouvert commence à son début")
    func newBookStartsAtItsBeginning() {
        #expect(bookmarks.position(inBook: "ms", leaving: "gs:c45") == "ms:p")
    }

    @Test("Revenir à un tome ramène au chapitre où on l'a laissé")
    func returningToABook() {
        _ = bookmarks.position(inBook: "ms", leaving: "gs:c45")
        #expect(bookmarks.position(inBook: "gs", leaving: "ms:c3") == "gs:c45")
        #expect(bookmarks.position(inBook: "ms", leaving: "gs:c46") == "ms:c3")
    }

    @Test("Un chapitre retenu qui n'existe plus est ignoré")
    func unknownBookmark() {
        bookmarks.defaults.set("gs:c999", forKey: "bookmark.red-rising.gs")
        #expect(bookmarks.position(inBook: "gs", leaving: "ms:p") == "gs:p")
    }
}
