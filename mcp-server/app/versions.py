"""Le fichier de l'app iOS : chaque fiche, découpée en versions (voir docs/plan-agentique.md)."""

from typing import Any

from app.chapters import Chapter
from app.character_view import CharacterView, GroupView, RelationView, view_character
from app.loading import SeriesData
from app.search import known_names
from app.series import Color, Edition, GroupKind, Language, in_edition


def app_content(data: SeriesData, language: Language, edition: Edition) -> dict[str, Any]:
    """Tout ce que l'app doit savoir d'une série, prêt à écrire en JSON.

    `language` est la langue des descriptions, `edition` celle du livre lu : noms, titres et vocabulaire.
    """
    return {
        "series": data.series.id,
        "title": in_edition(data.series.title, edition),
        "short": in_edition(data.series.short, edition),
        # « books » ou « tv » : l'app écrit « Chapitre 12 » ou « Épisode 3 ».
        "medium": data.series.medium,
        "language": language,
        "edition": edition,
        "books": [
            {
                "id": book.id,
                # Le titre d'un tome vient du livre lu ; « Saison 1 » est un mot de l'app.
                "title": in_edition(book.title, language if data.series.medium == "tv" else edition),
                "short": in_edition(book.short, edition),
            }
            for book in data.series.books
        ],
        "positions": data.positions,
        # Le titre et le narrateur des sections, pour choisir sa position.
        "chapters": {
            position: announced
            for position, chapter in data.chapters.items()
            if (announced := chapter_content(chapter, edition))
        },
        # Dans l'ordre d'affichage.
        "group_kinds": [group_kind_content(kind, language) for kind in data.series.groupKinds],
        # Les couleurs des castes, telles que nommées dans les fiches, et leur teinte à l'écran.
        "colors": [color_content(color, edition) for color in data.series.colors],
        "characters": [character_content(character_id, data, language, edition) for character_id in data.characters],
    }


def chapter_content(chapter: Chapter, edition: Edition) -> dict[str, Any]:
    """Un titre inconnu dans l'édition lue est omis, plutôt que montré dans l'autre langue."""
    content = {}
    title = getattr(chapter.title, edition) if chapter.title else None
    if title:
        content["title"] = title
    if chapter.narrator:
        content["narrator"] = in_edition(chapter.narrator, edition)
    return content


def color_content(color: Color, edition: Edition) -> dict[str, Any]:
    """La couleur d'une caste et la particule de ses noms (« au »). Ce qui ne s'applique pas est omis."""
    content = {"name": in_edition(color.name, edition), "hex": color.hex}
    if color.finish:
        content["finish"] = color.finish
    if color.particle:
        content["particle"] = in_edition(color.particle, edition)
    return content


def group_kind_content(kind: GroupKind, language: Language) -> dict[str, Any]:
    """Une sorte de groupe et ses libellés. L'app n'en connait aucune d'avance."""
    content = {
        "id": kind.id,
        "label": getattr(kind.label, language),
        "plural": getattr(kind.plural, language),
    }
    if kind.description:
        content["description"] = getattr(kind.description, language)
    if kind.context:
        content["context"] = getattr(kind.context, language)
    return content


def character_content(character_id: str, data: SeriesData, language: Language, edition: Edition) -> dict[str, Any]:
    """Un personnage : ce qui ne change jamais, puis ses versions."""
    content: dict[str, Any] = {"id": character_id}
    # Pour accorder les libellés de l'app : « époux » ou « épouse ».
    gender = data.characters[character_id].gender
    if gender:
        content["gender"] = gender
    content["versions"] = character_versions(character_id, data, language, edition)
    return content


def character_versions(
    character_id: str, data: SeriesData, language: Language, edition: Edition
) -> list[dict[str, Any]]:
    """Une version complète de la fiche chaque fois que le lecteur apprend quelque chose.

    L'app prend la dernière version dont le `from` est atteint. Avant la première, le personnage est inconnu.
    """
    versions = []
    previous = None
    for position in data.positions:
        view = view_character(character_id, position, data, edition=edition, language=language)
        if view is None:
            continue
        content = version_content(view)
        content["search_names"] = search_names(character_id, position, data)
        if content != previous:
            versions.append({"from": position, **content})
            previous = content
    return versions


def version_content(view: CharacterView) -> dict[str, Any]:
    """La fiche sans ses champs vides, ni ce que l'app sait déjà.

    `is_new` se déduit : le lecteur est exactement au `from` de la première version.
    """
    rewritten = {"groups", "former_groups", "relations", "former_relations"}
    content = view.model_dump(exclude={"reader_position", "is_new"} | rewritten)
    content["groups"] = [group_content(group) for group in view.groups]
    content["former_groups"] = [group_content(group) for group in view.former_groups]
    content["relations"] = [relation_content(relation) for relation in view.relations]
    content["former_relations"] = [relation_content(relation) for relation in view.former_relations]
    return {field: value for field, value in content.items() if value not in (None, [])}


def search_names(character_id: str, position: str, data: SeriesData) -> list[str]:
    """Les noms connus du lecteur, dans toutes les éditions, en minuscules et sans accents."""
    names = known_names(data.characters[character_id], position, data)
    return list(dict.fromkeys(names))


def group_content(group: GroupView) -> dict[str, Any]:
    """Un groupe, avec l'id qui permet à l'app d'ouvrir sa page. Les libellés sont dans `group_kinds`."""
    return {"id": group.id, "name": group.name, "kind": group.kind}


def relation_content(relation: RelationView) -> dict[str, Any]:
    """Une relation, avec l'id qui permet à l'app d'ouvrir l'autre fiche."""
    content = {"type": relation.type, "id": relation.target_id, "name": relation.name}
    if relation.disproved:
        content["disproved"] = True
    return content


def with_release(content: dict[str, Any], published: dict[str, Any] | None) -> dict[str, Any]:
    """Ajoute le numéro de publication : il augmente seulement si le contenu a changé."""
    if published is None:
        return {"release": 1, **content}
    release = published["release"]
    if published != {"release": release, **content}:
        release += 1
    return {"release": release, **content}
