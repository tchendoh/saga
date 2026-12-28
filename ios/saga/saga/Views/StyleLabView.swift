//
//  StyleLabView.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Pour juger un style avec les vraies cartes, en clair et en sombre, et en essayer d'autres. Absent de l'app publiée.
struct StyleLabView: View {
    let content: SagaContent
    let position: String

    @State private var isDark = false

    var body: some View {
        CardList {
            Section {
                Toggle("Mode sombre", isOn: $isDark).card().cardRow()
            }
            NavigationLink("Essayer la roue des chapitres") {
                ChapterWheelLab(content: content, position: position)
            }
            .card()
            .cardRow()
            Section("Choix du chapitre") {
                ChapterDialSample(content: content, position: position).card().cardRow()
            }
            Section("Étiquettes") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), alignment: .leading)], alignment: .leading, spacing: 10) {
                    Tag(text: SheetLabels.narrator(gender: "m"))
                    Tag(text: SheetLabels.dead(gender: "m"))
                    ForEach(content.colors, id: \.name) { Tag(text: $0.name, color: Color(of: $0)) }
                }
                .card()
                .cardRow()
            }
            Section("Cartes") {
                ForEach(samples) {
                    CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
                }
            }
        }
        .preferredColorScheme(isDark ? .dark : .light)
        .navigationTitle("Lab de style")
        .navigationBarTitleDisplayMode(.inline)
    }

    /// Les cas difficiles d'abord (narration, mort), puis un personnage par caste, parmi ceux que le lecteur connait.
    private var samples: [KnownCharacter] {
        let known = content.characters(at: position).sortedByName()
        let special = known.filter { !StatusTags.isEmpty(for: $0) }
        let castes = content.colors.compactMap { color in known.first { $0.sheet.color == color.name } }
        var seen = Set<String>()
        return (special + castes).filter { seen.insert($0.id).inserted }
    }
}

/// La carte seule, dans le Lab. La position est à part : la vraie ne change pas.
private struct ChapterDialSample: View {
    let content: SagaContent
    @State var position: String

    var body: some View {
        ChapterDial(content: content, position: $position)
            .sensoryFeedback(.selection, trigger: position)
    }
}
#endif
