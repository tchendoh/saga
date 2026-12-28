//
//  Bookmarks.swift
//  saga
//

import Foundation

/// Le chapitre où le lecteur a laissé chaque tome, pour l'y ramener.
nonisolated struct Bookmarks {
    let content: SagaContent
    var defaults = UserDefaults.standard

    /// Retient où on laisse le tome en cours, puis donne la position dans l'autre : là où on l'avait laissé, ou son début.
    func position(inBook newBook: String, leaving position: String) -> String? {
        if let book = content.book(ofPosition: position) {
            defaults.set(position, forKey: key(book.id))
        }
        let sections = content.sections(ofBook: newBook)
        // Le chapitre retenu peut avoir disparu d'une nouvelle version du fichier.
        if let saved = defaults.string(forKey: key(newBook)), sections.contains(saved) { return saved }
        return sections.first
    }

    private func key(_ bookID: String) -> String { "bookmark.\(content.series).\(bookID)" }
}
