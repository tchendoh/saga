"""Le fichier de l'app iOS : chaque fiche, découpée en versions (voir docs/plan-agentique.md)."""

from typing import Any

from app.character_view import CharacterView, RelationView, view_character
from app.loading import SeriesData
from app.series import in_edition


def app_content(data: SeriesData) -> dict[str, Any]:
    """Tout ce que l'app doit savoir d'une série, prêt à écrire en JSON."""
    return {
        "series": data.series.id,
        "books": [{"id": book.id, "title": in_edition(book.title, "en")} for book in data.series.books],
        "positions": data.positions,
        "characters": [
            {"id": character_id, "versions": character_versions(character_id, data)}
            for character_id in data.characters
        ],
    }


def character_versions(character_id: str, data: SeriesData) -> list[dict[str, Any]]:
    """Une version complète de la fiche chaque fois que le lecteur apprend quelque chose.

    L'app prend la dernière version dont le `from` est atteint. Avant la première, le personnage est inconnu.
    """
    versions = []
    previous = None
    for position in data.positions:
        view = view_character(character_id, position, data)
        if view is None:
            continue
        content = version_content(view)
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
