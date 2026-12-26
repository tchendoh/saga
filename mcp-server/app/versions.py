"""Le fichier de l'app iOS : chaque fiche, découpée en versions (voir docs/plan-agentique.md)."""

from typing import Any

from app.character_view import CharacterView, RelationView, view_character
from app.loading import SeriesData
from app.search import known_names
from app.series import Edition, Language, in_edition


def app_content(data: SeriesData, language: Language, edition: Edition) -> dict[str, Any]:
    """Tout ce que l'app doit savoir d'une série, prêt à écrire en JSON.

    `language` est la langue des descriptions, `edition` celle du livre lu : noms, titres et vocabulaire.
    """
    return {
        "series": data.series.id,
        "language": language,
        "edition": edition,
        "books": [{"id": book.id, "title": in_edition(book.title, edition)} for book in data.series.books],
        "positions": data.positions,
        "characters": [character_content(character_id, data, language, edition) for character_id in data.characters],
    }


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
    content = view.model_dump(exclude={"reader_position", "is_new", "relations", "former_relations"})
    content["relations"] = [relation_content(relation) for relation in view.relations]
    content["former_relations"] = [relation_content(relation) for relation in view.former_relations]
    return {field: value for field, value in content.items() if value not in (None, [])}


def search_names(character_id: str, position: str, data: SeriesData) -> list[str]:
    """Les noms connus du lecteur, dans toutes les éditions, en minuscules et sans accents."""
    names = known_names(data.characters[character_id], position, data.positions)
    return list(dict.fromkeys(names))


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
