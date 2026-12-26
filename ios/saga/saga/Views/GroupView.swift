//
//  GroupView.swift
//  saga
//

import SwiftUI

/// Un groupe et ses membres, actuels puis anciens. Une section vide n'apparait pas.
struct GroupView: View {
    let group: KnownGroup
    let content: SagaContent
    let position: String

    var body: some View {
        List {
            Section {
            } header: {
                VStack(alignment: .leading, spacing: 4) {
                    PageTitle(group.group.name)
                    if let kind = content.groupKind(of: group.group) {
                        NavigationLink(value: GroupKindLink(id: kind.id)) {
                            Text(kind.fullLabel)
                        }
                        .font(.body)
                    }
                }
                .textCase(nil)
            }
            memberSection("Membres", group.members)
            memberSection("Autrefois", group.formerMembers)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { PositionToolbarItem(label: content.label(ofPosition: position)) }
    }

    @ViewBuilder private func memberSection(_ title: String, _ members: [KnownCharacter]) -> some View {
        if !members.isEmpty {
            Section(title) {
                ForEach(members) { character in
                    NavigationLink(value: CharacterLink(id: character.id)) {
                        CharacterRow(
                            character: character,
                            color: character.sheet.color.flatMap(content.color(named:)),
                            detail: nil
                        )
                    }
                }
            }
        }
    }
}

/// Une sorte de groupe : ce que c'est, puis les groupes que le lecteur connait.
struct GroupKindView: View {
    let kind: SagaContent.GroupKind
    let content: SagaContent
    let position: String

    var body: some View {
        List {
            Section {
                if let description = kind.description { Text(description) }
            } header: {
                VStack(alignment: .leading, spacing: 4) {
                    PageTitle(kind.plural)
                    if let context = kind.context {
                        Text(context).font(.body).foregroundStyle(Color.secondary)
                    }
                }
                .textCase(nil)
                .padding(.bottom, 8)
            }

            Section("Que vous connaissez") {
                ForEach(content.groups(ofKind: kind.id, at: position)) { group in
                    NavigationLink(value: GroupLink(id: group.id)) {
                        LabeledContent(group.group.name, value: countLabel(group.count))
                    }
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { PositionToolbarItem(label: content.label(ofPosition: position)) }
    }

    private func countLabel(_ count: Int) -> String {
        count == 1 ? "1 personnage" : "\(count) personnages"
    }
}

/// Le titre d'une page, dans l'entête d'une liste.
struct PageTitle: View {
    let text: String

    init(_ text: String) { self.text = text }

    var body: some View {
        Text(text)
            .font(.title.bold())
            .foregroundStyle(Color.primary)
            .accessibilityAddTraits(.isHeader)
    }
}

/// Ce qu'on touche pour ouvrir la page d'un groupe.
struct GroupLink: Hashable {
    let id: String
    private let visit = UUID()
}

/// Ce qu'on touche pour ouvrir la page d'une sorte de groupe.
struct GroupKindLink: Hashable {
    let id: String
    private let visit = UUID()
}
