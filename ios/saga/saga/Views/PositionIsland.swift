//
//  PositionIsland.swift
//  saga
//

import SwiftUI

/// Le chapitre du lecteur, au bas de l'écran : son titre, son narrateur et son numéro. Le toucher change de position.
struct PositionIsland: View {
    let content: SagaContent
    @Binding var position: String

    @State private var isChoosing = false

    var body: some View {
        Button {
            isChoosing = true
        } label: {
            ChapterLabel(content: content, position: position)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Changer de position")
        .sensoryFeedback(.selection, trigger: position)
        .sheet(isPresented: $isChoosing) {
            NavigationStack {
                PositionPickerView(content: content, current: position) { newPosition in
                    position = newPosition
                    isChoosing = false
                }
            }
            .presentationDetents([.medium, .large])
        }
    }
}

/// Le titre et le narrateur d'un chapitre à gauche, son numéro à droite.
struct ChapterLabel: View {
    let content: SagaContent
    let position: String

    @Environment(\.screenWidth) private var screenWidth

    /// La loupe, le micro et les marges qui entourent l'ile.
    private static let surroundings: CGFloat = 200

    var body: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: -4) {
                // Sans titre connu, « Prologue » ou « Chapitre 4 » en tient lieu.
                Text(chapter?.title ?? content.sectionLabel(ofPosition: position))
                    .font(.chapterTitle)
                    .minimumScaleFactor(0.7)
                if let narrator = chapter?.narrator {
                    Text(narrator)
                        .font(.chapterNarrator)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            if let number = content.chapterNumber(ofPosition: position) {
                Text(String(number))
                    .font(.title2.weight(.bold))
                    .monospacedDigit()
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 6)
        // Une largeur fixe : l'ile ne doit pas changer de taille à chaque titre.
        .frame(width: min(max(screenWidth - Self.surroundings, 140), 320))
        .contentShape(.rect)
        .accessibilityElement()
        .accessibilityLabel(accessibilityLabel)
    }

    private var chapter: SagaContent.Chapter? { content.chapterForPicking(at: position) }

    private var accessibilityLabel: String {
        [content.label(ofPosition: position), chapter?.title, chapter?.narrator.map { "raconté par \($0)" }]
            .compactMap(\.self)
            .joined(separator: ", ")
    }
}

private extension Font {
    /// Deux lignes doivent tenir dans la barre d'iOS.
    static let chapterTitle = custom("Alegreya", size: 18, relativeTo: .subheadline).weight(.bold)
    static let chapterNarrator = custom("Alegreya", size: 15, relativeTo: .caption)
}

extension EnvironmentValues {
    /// La largeur de l'app, que la barre du bas ne connait pas.
    @Entry var screenWidth: CGFloat = 0
}

/// L'ile au bas d'un écran, dans la barre d'iOS.
struct PositionIslandItem: ToolbarContent {
    let content: SagaContent
    @Binding var position: String

    var body: some ToolbarContent {
        ToolbarItem(placement: .bottomBar) {
            PositionIsland(content: content, position: $position)
        }
    }
}
