//
//  PositionIsland.swift
//  saga
//

import SwiftUI

/// Le chapitre du lecteur, au bas de l'écran : son titre, son narrateur et son numéro. Le toucher l'ouvre en carte pour changer de chapitre.
struct PositionIsland: View {
    let content: SagaContent
    @Binding var position: String

    /// La section sous le repère de la règle. Nil quand la carte est fermée.
    @State private var picked: String?
    @Environment(\.screenWidth) private var screenWidth
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Button {
            picked = position
        } label: {
            ChapterLabel(content: content, position: picked ?? position)
        }
        .buttonStyle(.plain)
        .accessibilityHint("Changer de chapitre")
        .sensoryFeedback(.selection, trigger: picked ?? position)
        // La transition est celle d'iOS : l'ile de verre devient la carte.
        .popover(isPresented: isOpen) {
            ChapterDial(content: content, position: pickedInCard)
                .padding(.horizontal, 24)
                .padding(.vertical, 18)
                .frame(width: min(screenWidth - 48, 360))
                .presentationCompactAdaptation(.popover)
        }
        // On peut quitter l'app sans refermer la carte : le choix ne doit pas se perdre.
        .onChange(of: scenePhase) {
            if scenePhase == .background, let picked { position = picked }
        }
    }

    /// L'écran change seulement quand la carte se ferme : un geste trop long ne dévoile rien.
    private var isOpen: Binding<Bool> {
        Binding {
            picked != nil
        } set: { isOpen in
            guard !isOpen, let picked else { return }
            withAnimation { position = picked }
            self.picked = nil
        }
    }

    private var pickedInCard: Binding<String> {
        Binding {
            picked ?? position
        } set: { newPosition in
            // L'élan peut durer pendant que la carte se ferme : elle ne doit pas se rouvrir.
            if picked != nil { picked = newPosition }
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
