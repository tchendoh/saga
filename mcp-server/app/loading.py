"""Lecture des fiches YAML d'une série."""

from pathlib import Path
from typing import Any

import yaml

from app.character import Character
from app.paths import DATA_DIR
from app.positions import series_positions
from app.series import Chapter, Series, StrictModel


class SeriesData(StrictModel):
    """Une série prête à consulter. `characters` associe chaque id à sa fiche."""

    series: Series
    positions: list[str]
    characters: dict[str, Character]
    # « rr:c1 » -> son titre et son narrateur. Une section absente n'a ni l'un ni l'autre.
    chapters: dict[str, Chapter] = {}


def load_series(folder: Path) -> SeriesData:
    """Lit et valide toutes les fiches d'une série de livres."""
    series = Series.model_validate(_read_yaml(folder / "series.yaml"))
    if series.medium != "books":
        raise NotImplementedError("les séries télé ne sont pas encore prises en charge")
    positions = series_positions(series.books)

    first_mentions = find_first_mentions(_read_sections(folder / "appearances"), positions)
    characters: dict[str, Character] = {}
    for path in sorted((folder / "characters").glob("*.yaml")):
        character = Character.model_validate(_read_yaml(path))
        if not character.introduced:
            if character.id not in first_mentions:
                raise ValueError(f"{path.name} : ni « introduced » ni présence dans un chapitre")
            character.introduced = first_mentions[character.id]
        if character.id in characters:
            raise ValueError(f"{path.name} : l'id « {character.id} » existe déjà")
        characters[character.id] = character

    chapters = {position: Chapter.model_validate(chapter) for position, chapter in _read_sections(folder / "chapters").items()}
    data = SeriesData(series=series, positions=positions, characters=characters, chapters=chapters)
    problems = find_problems(data)
    if problems:
        raise ValueError("Données invalides :\n- " + "\n- ".join(problems))
    return data


def load_red_rising() -> SeriesData:
    return load_series(DATA_DIR / "red-rising")


def find_first_mentions(appearances: dict[str, list[str]], positions: list[str]) -> dict[str, str]:
    """Pour chaque personnage, la première position où il est nommé."""
    for position in appearances:
        if position not in positions:
            raise ValueError(f"présences : position inconnue « {position} »")
    first_mentions: dict[str, str] = {}
    for position in positions:
        for character_id in appearances.get(position, []):
            first_mentions.setdefault(character_id, position)
    return first_mentions


def find_problems(data: SeriesData) -> list[str]:
    """Références vers une position, une couleur, un groupe ou un personnage qui n'existent pas."""
    positions = set(data.positions)
    colors = {color.id for color in data.series.colors}
    groups = {group.id for group in data.series.groups}
    problems = find_group_problems(data)
    problems += [f"chapitres : position inconnue « {label} »" for label in data.chapters if label not in positions]
    for character in data.characters.values():
        for label in _labels(character):
            if label not in positions:
                problems.append(f"{character.id} : position inconnue « {label} »")
        for color in character.colors:
            if color.value not in colors:
                problems.append(f"{character.id} : couleur inconnue « {color.value} »")
        for membership in character.memberships:
            if membership.group not in groups:
                problems.append(f"{character.id} : groupe inconnu « {membership.group} »")
        for relation in character.relations:
            if relation.value.target not in data.characters:
                problems.append(f"{character.id} : personnage inconnu « {relation.value.target} »")
    return problems


def find_group_problems(data: SeriesData) -> list[str]:
    """Sortes de groupes non déclarées, ou qui se terminent à une position qui n'existe pas."""
    kinds = {kind.id for kind in data.series.groupKinds}
    problems = [
        f"groupe {group.id} : sorte inconnue « {group.kind} »" for group in data.series.groups if group.kind not in kinds
    ]
    for kind in data.series.groupKinds:
        if kind.until and kind.until not in data.positions:
            problems.append(f"sorte {kind.id} : position inconnue « {kind.until} »")
    return problems


def _labels(character: Character) -> list[str]:
    """Toutes les positions citées dans une fiche."""
    dated = [
        *character.names,
        *character.aliases,
        *character.colors,
        *character.roles,
        *character.memberships,
        *character.titles,
        *character.relations,
        *character.facts,
    ]
    if character.death:
        dated.append(character.death)
    labels = [character.introduced] + [entry.since for entry in dated]
    for entry in [*character.memberships, *character.titles, *character.relations]:
        if entry.until and entry.until != "unknown":
            labels.append(entry.until)
    labels += [relation.disproved for relation in character.relations if relation.disproved]
    return labels


def _read_yaml(path: Path) -> dict:
    return yaml.safe_load(path.read_text(encoding="utf-8")) or {}


def _read_sections(folder: Path) -> dict[str, Any]:
    """Un dossier qui a un fichier par tome, organisé par section : « rr:c1 » -> ce que le fichier en dit."""
    sections = {}
    for path in sorted(folder.glob("*.yaml")):
        for section, content in _read_yaml(path).items():
            sections[f"{path.stem}:{section}"] = content
    return sections
