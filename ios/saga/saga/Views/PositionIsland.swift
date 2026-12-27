//
//  PositionIsland.swift
//  saga
//

import SwiftUI

/// Où est rendu le lecteur, au bas de l'écran. Toucher le texte change de position, la flèche avance d'une section.
struct PositionIsland: View {
    let content: SagaContent
    @Binding var position: String

    @State private var isChoosing = false

    var body: some View {
        HStack(spacing: 4) {
            Button {
                isChoosing = true
            } label: {
                VStack(alignment: .leading, spacing: 0) {
                    Text(content.book(ofPosition: position)?.title ?? "")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Text(content.sectionLabel(ofPosition: position))
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                        .contentTransition(.numericText())
                }
                .lineLimit(1)
                .frame(minWidth: 96, alignment: .leading)
                .contentShape(.rect)
            }
            .accessibilityLabel(content.label(ofPosition: position))
            .accessibilityHint("Changer de position")

            if let next = content.section(after: position) {
                Button {
                    withAnimation { position = next }
                } label: {
                    Image(systemName: "arrow.right")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                        .contentShape(.rect)
                }
                .accessibilityLabel("Passer à : \(content.label(ofPosition: next))")
            }
        }
        .buttonStyle(.plain)
        .padding(.leading, 16)
        .padding(.trailing, 2)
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
