"""La fiche d'un personnage telle que le lecteur a le droit de la voir."""

import re

from pydantic import Field

from app.character import Character, Dated, Membership, Ranged
from app.loading import SeriesData
from app.series import Edition, Language, StrictModel, in_edition
from app.visibility import can_show_now, has_happened, is_reached, is_visible


class GroupView(StrictModel):
    name: str
    # La sorte en mots, pour Claude : « Maison », « À l'Institut ».
    label: str
    context: str | None
    # Pour le fichier de l'app seulement. Exclus des réponses.
    id: str = Field(exclude=True)
    kind: str = Field(exclude=True)


class RelationView(StrictModel):
    type: str
    name: str
    # Pour le fichier de l'app seulement. Exclu des réponses : un id peut trahir un nom à venir.
    target_id: str = Field(exclude=True)
    # Vrai si l'histoire a révélé que ce lien était faux.
    disproved: bool = False


class CharacterView(StrictModel):
    """Seulement ce que le lecteur connait. C'est tout ce qui peut sortir du serveur."""

    reader_position: str
    name: str
    is_new: bool
    previous_names: list[str]
    aliases: list[str]
    color: str | None
    roles: list[str]
    groups: list[GroupView]
    former_groups: list[GroupView]
    titles: list[str]
    former_titles: list[str]
    relations: list[RelationView]
    former_relations: list[RelationView]
    facts: list[str]
    death: str | None


def view_character(
    character_id: str, reader_position: str, data: SeriesData, edition: Edition = "en", language: Language = "fr"
) -> CharacterView | None:
    """La fiche filtrée, ou None si le lecteur ne connait pas ce personnage (ou s'il n'existe pas)."""
    character = data.characters.get(character_id)
    if character is None or not is_reached(character.introduced, reader_position, data.positions):
        return None

    def visible[T: Dated](info_type: str, entries: list[T]) -> list[T]:
        return visible_entries(info_type, entries, character, reader_position, data)

    def happened(label: str) -> bool:
        return has_happened(label, reader_position, data.positions, data.series.medium)

    def ended(entry: Ranged) -> bool:
        return entry.until is not None and happened(entry.until)

    # Un lien dont la fin n'est pas datée reste caché, pour ne rien divulguer.
    memberships = [m for m in visible("memberships", character.memberships) if m.until != "unknown"]
    titles = [t for t in visible("titles", character.titles) if t.until != "unknown"]
    relations = [r for r in visible("relations", character.relations) if r.until != "unknown"]

    groups = {group.id: group for group in data.series.groups}
    kinds = {kind.id: kind for kind in data.series.groupKinds}

    def group_view(membership: Membership) -> GroupView:
        group = groups[membership.group]
        kind = kinds[group.kind]
        return GroupView(
            name=in_edition(group.name, edition),
            label=getattr(kind.label, language),
            context=getattr(kind.context, language) if kind.context else None,
            id=group.id,
            kind=kind.id,
        )

    def membership_ended(membership: Membership) -> bool:
        """La fin notée dans la fiche ou, à défaut, celle de la sorte : l'Institut se termine pour tous en même temps."""
        until = membership.until or kinds[groups[membership.group].kind].until
        return until is not None and happened(until)

    color_names = {color.id: in_edition(color.name, edition) for color in data.series.colors}

    def relation_views(entries: list) -> list[RelationView]:
        views = []
        for relation in entries:
            target = data.characters[relation.value.target]
            # Une relation ne doit pas révéler un personnage que le lecteur n'a pas rencontré.
            if not is_reached(target.introduced, reader_position, data.positions):
                continue
            disproved = relation.disproved is not None and happened(relation.disproved)
            name = known_name(target, reader_position, data, edition)
            views.append(
                RelationView(type=relation.value.type, name=name, target_id=target.id, disproved=disproved)
            )
        return views

    names = [in_edition(name.value, edition) for name in visible("names", character.names)]
    colors = visible("colors", character.colors)
    # Le titre du chapitre annonce son narrateur : un rôle est visible dès qu'on atteint ce chapitre.
    roles = [r.value for r in character.roles if is_reached(r.since, reader_position, data.positions)]

    facts = visible("facts", character.facts)
    # Les brouillons sont des portraits successifs : seul le plus récent compte.
    drafts = [fact for fact in facts if fact.draft]
    facts = [fact for fact in facts if not fact.draft or fact is drafts[-1]]

    death = None
    if character.death and visible("death", [character.death]):
        death = replace_terms(getattr(character.death.value, language), data, edition)

    return CharacterView(
        reader_position=reader_position,
        name=known_name(character, reader_position, data, edition),
        is_new=character.introduced == reader_position,
        previous_names=names[:-1],
        aliases=[in_edition(alias.value, edition) for alias in visible("aliases", character.aliases)],
        color=color_names[colors[-1].value] if colors else None,
        roles=roles,
        groups=[group_view(m) for m in memberships if not membership_ended(m)],
        former_groups=[group_view(m) for m in memberships if membership_ended(m)],
        titles=[in_edition(t.value, edition) for t in titles if not ended(t)],
        former_titles=[in_edition(t.value, edition) for t in titles if ended(t)],
        relations=relation_views([r for r in relations if not ended(r)]),
        former_relations=relation_views([r for r in relations if ended(r)]),
        facts=[
            replace_terms(getattr(fact.value, language) or fact.value.fr or fact.value.en, data, edition)
            for fact in facts
        ],
        death=death,
    )


def visible_entries[T: Dated](
    info_type: str, entries: list[T], character: Character, reader_position: str, data: SeriesData
) -> list[T]:
    """Les informations que le lecteur a le droit de voir, de la plus ancienne à la plus récente."""
    shown = []
    for entry in entries:
        # Un épisode vu montre tout ce qu'il contient ; un chapitre en cours, seulement certains types.
        show_now = data.series.medium == "tv" or can_show_now(info_type, entry.since, character.introduced)
        if is_visible(entry.since, reader_position, data.positions, show_now):
            shown.append(entry)
    return sorted(shown, key=lambda entry: data.positions.index(entry.since))


def known_name(character: Character, reader_position: str, data: SeriesData, edition: Edition) -> str:
    """Le dernier nom connu du lecteur ou, si aucun n'est révélé, le premier surnom."""
    names = visible_entries("names", character.names, character, reader_position, data)
    if names:
        return in_edition(names[-1].value, edition)
    aliases = visible_entries("aliases", character.aliases, character, reader_position, data)
    return in_edition(aliases[0].value, edition)


def replace_terms(text: str, data: SeriesData, edition: Edition) -> str:
    """Remplace chaque marqueur {term:id} par le terme de l'édition lue."""
    terms = {term.id: in_edition(term.name, edition) for term in data.series.terms}
    return re.sub(r"\{term:([a-z0-9-]+)\}", lambda match: terms[match[1]], text)
