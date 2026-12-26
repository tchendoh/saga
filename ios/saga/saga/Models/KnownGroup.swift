//
//  KnownGroup.swift
//  saga
//

import Foundation

/// Un groupe et les membres que le lecteur lui connait. Le vrai total n'est jamais donné : il trahirait la suite.
nonisolated struct KnownGroup: Identifiable, Equatable, Sendable {
    let group: CharacterSheet.Group
    /// En ordre alphabétique, comme la liste des personnages.
    let members: [KnownCharacter]
    let formerMembers: [KnownCharacter]

    var id: String { group.id }
    var count: Int { members.count + formerMembers.count }
}

nonisolated extension SagaContent {
    /// Un groupe, ou nil si le lecteur n'en connait aucun membre.
    func group(id: String, at position: String) -> KnownGroup? {
        knownGroups(at: position).first { $0.id == id }
    }

    /// Les groupes connus d'une sorte, les plus nombreux en premier.
    func groups(ofKind kindID: String, at position: String) -> [KnownGroup] {
        knownGroups(at: position)
            .filter { $0.group.kind == kindID }
            .sorted {
                $0.count == $1.count
                    ? $0.group.name.localizedStandardCompare($1.group.name) == .orderedAscending
                    : $0.count > $1.count
            }
    }

    func groupKind(id: String) -> GroupKind? {
        groupKinds.first { $0.id == id }
    }

    /// Construits à partir des fiches visibles seulement : rien ne dépasse la position.
    private func knownGroups(at position: String) -> [KnownGroup] {
        let known = characters(at: position).sortedByName()
        let groups = Set(known.flatMap { $0.sheet.groups + $0.sheet.formerGroups })
        return groups.map { group in
            let members = known.filter { $0.sheet.groups.contains(group) }
            let former = known.filter { $0.sheet.formerGroups.contains(group) && !members.contains($0) }
            return KnownGroup(group: group, members: members, formerMembers: former)
        }
    }
}
