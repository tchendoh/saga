//
//  ReadingPosition.swift
//  saga
//

/// Se déplacer dans la saga. Une position est la section en cours : « gs:c20 », chapitre 20 de Golden Son.
nonisolated extension SagaContent {
    /// Les sections d'un tome, dans l'ordre : ouverture, prologue, chapitres, épilogue.
    func sections(ofBook bookID: String) -> [String] {
        positions.filter { $0.hasPrefix("\(bookID):") }
    }

    /// Toutes les sections de la saga. Un tome seul (« gs ») n'en est pas une.
    var sections: [String] {
        positions.filter { $0.contains(":") }
    }

    func book(ofPosition position: String) -> Book? {
        let bookID = position.prefix { $0 != ":" }
        return books.first { $0.id == bookID }
    }

    func section(after position: String) -> String? { section(1, from: position) }
    func section(before position: String) -> String? { section(-1, from: position) }

    /// Le nombre de sections entre deux positions : négatif si on recule.
    func distance(from start: String, to end: String) -> Int? {
        let sections = sections
        guard let start = sections.firstIndex(of: start), let end = sections.firstIndex(of: end) else { return nil }
        return end - start
    }

    private func section(_ offset: Int, from position: String) -> String? {
        let sections = sections
        guard let index = sections.firstIndex(of: position), sections.indices.contains(index + offset) else { return nil }
        return sections[index + offset]
    }

    /// 20 pour « gs:c20 ». Nil pour un prologue, un épilogue ou une ouverture.
    func chapterNumber(ofPosition position: String) -> Int? {
        let section = position.drop { $0 != ":" }.dropFirst()
        return section.first == "c" ? Int(section.dropFirst()) : nil
    }

    /// « Chapitre 20 », sans le tome.
    func sectionLabel(ofPosition position: String) -> String {
        let section = position.drop { $0 != ":" }.dropFirst()
        if section == "p" { return "Prologue" }
        if section == "e" { return "Épilogue" }
        if let chapter = chapterNumber(ofPosition: position) { return "Chapitre \(chapter)" }
        // Le vrai titre d'une ouverture pourrait trahir l'histoire : on ne le montre pas.
        return section.isEmpty ? "" : "Ouverture"
    }

    /// « Golden Son, chapitre 20 ».
    func label(ofPosition position: String) -> String {
        guard let book = book(ofPosition: position) else { return "" }
        let section = sectionLabel(ofPosition: position)
        return section.isEmpty ? book.title : "\(book.title), \(section.lowercased())"
    }
}
