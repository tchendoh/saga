//
//  ReadingPosition.swift
//  saga
//

/// Se déplacer dans la saga. Une position est une section : « gs:c20 », le chapitre 20 de Golden Son,
/// ou « s01e03 », le troisième épisode de la saison 1. Un chapitre est en cours ; un épisode a été vu.
nonisolated extension SagaContent {
    /// Les sections d'un tome, dans l'ordre : ouverture, prologue, chapitres, épilogue. Ou les épisodes d'une saison.
    func sections(ofBook bookID: String) -> [String] {
        positions.filter { $0.hasPrefix(bookID + sectionSeparator) }
    }

    /// Toutes les sections de la saga. Un tome seul (« gs ») n'en est pas une.
    var sections: [String] {
        positions.filter { $0.contains(sectionSeparator) }
    }

    func book(ofPosition position: String) -> Book? {
        books.first { position == $0.id || position.hasPrefix($0.id + sectionSeparator) }
    }

    /// Ce qui sépare le tome de la section : « gs:c20 », « s01e03 ».
    private var sectionSeparator: String { medium == .tv ? "e" : ":" }

    /// Ce qui suit le séparateur : « c20 », « p », « 03 ». Vide pour un tome seul.
    private func sectionCode(ofPosition position: String) -> Substring {
        guard let book = book(ofPosition: position) else { return "" }
        return position.dropFirst(book.id.count + sectionSeparator.count)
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

    /// 20 pour « gs:c20 », 3 pour « s01e03 ». Nil pour un prologue, un épilogue ou une ouverture.
    func sectionNumber(ofPosition position: String) -> Int? {
        let code = sectionCode(ofPosition: position)
        if medium == .tv { return Int(code) }
        return code.first == "c" ? Int(code.dropFirst()) : nil
    }

    /// « Chapitre 20 » ou « Épisode 3 », sans le tome.
    func sectionLabel(ofPosition position: String) -> String {
        let code = sectionCode(ofPosition: position)
        if code.isEmpty { return "" }
        if let number = sectionNumber(ofPosition: position) { return "\(medium.sectionName) \(number)" }
        if code == "p" { return "Prologue" }
        if code == "e" { return "Épilogue" }
        // Le vrai titre d'une ouverture pourrait trahir l'histoire : on ne le montre pas.
        return "Ouverture"
    }

    /// Ce qu'on affiche à côté du numéro : le titre de la section ou, s'il est inconnu, « Épisode » ou « Prologue ».
    func sectionHeading(ofPosition position: String) -> String {
        if let title = chapterForPicking(at: position)?.title { return title }
        return sectionNumber(ofPosition: position) == nil ? sectionLabel(ofPosition: position) : medium.sectionName
    }

    /// « Golden Son, chapitre 20 » ou « Saison 1, épisode 3 ».
    func label(ofPosition position: String) -> String {
        guard let book = book(ofPosition: position) else { return "" }
        let section = sectionLabel(ofPosition: position)
        return section.isEmpty ? book.title : "\(book.title), \(section.lowercased())"
    }
}

/// Les mots d'une saga en livres ou d'une série télé.
nonisolated extension SagaContent.Medium {
    var bookName: String { self == .tv ? "Saison" : "Tome" }
    var sectionName: String { self == .tv ? "Épisode" : "Chapitre" }
}
