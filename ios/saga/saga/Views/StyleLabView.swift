//
//  StyleLabView.swift
//  saga
//

#if DEBUG
import SwiftUI

/// Pour comparer des styles avec les vraies cartes avant d'en choisir un. Absent de l'app publiée.
struct StyleLabView: View {
    let content: SagaContent
    let position: String

    @State private var tagStyle = TagStyle.tinted
    @State private var isDark = false

    var body: some View {
        List {
            Section {
                Picker("Étiquettes", selection: $tagStyle) {
                    ForEach(TagStyle.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)
                Toggle("Mode sombre", isOn: $isDark)
            }
            Section("Étiquettes") {
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 80), alignment: .leading)], alignment: .leading, spacing: 10) {
                    Tag(text: SheetLabels.narrator(gender: "m"))
                    Tag(text: SheetLabels.dead(gender: "m"))
                    ForEach(content.colors, id: \.name) { Tag(text: $0.name, color: Color(of: $0)) }
                }
            }
            Section("Cartes") {
                ForEach(samples) {
                    CharacterCard(character: $0, content: content, detail: $0.sheet.facts.last)
                }
            }
        }
        .cardList()
        .environment(\.tagStyle, tagStyle)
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
#endif
