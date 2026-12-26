"""Lecture des fiches YAML d'une série."""

from pathlib import Path

import yaml

from app.character import Character
from app.paths import DATA_DIR
from app.positions import series_positions
from app.series import Series, StrictModel
from app.uid import new_uid


class SeriesData(StrictModel):
    """Une série prête à consulter. `characters` associe chaque id à sa fiche."""

    series: Series
    positions: list[str]
    characters: dict[str, Character]


def load_series(folder: Path) -> SeriesData:
    """Lit et valide toutes les fiches d'une série de livres."""
    series = Series.model_validate(_read_yaml(folder / "series.yaml"))
    if series.medium != "books":
        raise NotImplementedError("les séries télé ne sont pas encore prises en charge")
    positions = series_positions(series.books)

    first_mentions = find_first_mentions(_read_appearances(folder), positions)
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

    data = SeriesData(series=series, positions=positions, characters=characters)
    problems = find_problems(data) + find_uid_problems(characters)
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


def find_uid_problems(characters: dict[str, Character]) -> list[str]:
    """Fiches sans identifiant unique, ou qui partagent le même."""
    problems = []
    owners: dict[str, str] = {}
    for character in characters.values():
        if not character.uid:
            problems.append(f"{character.id} : uid manquant, ajoutez par exemple « uid: {new_uid()} »")
        elif character.uid in owners:
            problems.append(f"{character.id} : même uid que « {owners[character.uid]} »")
        else:
            owners[character.uid] = character.id
    return problems


def find_problems(data: SeriesData) -> list[str]:
    """Références vers une position, une couleur, un groupe ou un personnage qui n'existent pas."""
    positions = set(data.positions)
    colors = {color.id for color in data.series.colors}
    groups = {group.id for group in data.series.groups}
    problems = []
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


def _read_appearances(folder: Path) -> dict[str, list[str]]:
    """Les présences de tous les tomes : « rr:c1 » -> ids des personnages nommés."""
    appearances = {}
    for path in sorted((folder / "appearances").glob("*.yaml")):
        for section, character_ids in _read_yaml(path).items():
            appearances[f"{path.stem}:{section}"] = character_ids
    return appearances
