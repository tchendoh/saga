//
//  SheetLabels.swift
//  saga
//

/// Les mots de l'app autour d'une fiche, accordés au personnage. Sans genre connu, le libellé reste neutre.
nonisolated enum SheetLabels {
    /// `gender` est celui de la personne liée : l'épouse de Darrow est « Épouse » sur la fiche de Darrow.
    static func relation(_ type: String, gender: String?) -> String {
        switch type {
        case "spouse": agree(gender, "Mari", "Épouse", "Mariage")
        case "parent": agree(gender, "Père", "Mère", "Parent")
        case "child": agree(gender, "Fils", "Fille", "Enfant")
        case "sibling": agree(gender, "Frère", "Sœur", "Fratrie")
        case "mentor": "Mentor"
        case "student": "Élève"
        default: "Lien"
        }
    }

    static func dead(gender: String?) -> String {
        agree(gender, "Mort", "Morte", "Décès")
    }

    static func narrator(gender: String?) -> String {
        agree(gender, "Narrateur", "Narratrice", "Narration")
    }

    private static func agree(_ gender: String?, _ masculine: String, _ feminine: String, _ neutral: String) -> String {
        switch gender {
        case "m": masculine
        case "f": feminine
        default: neutral
        }
    }
}
