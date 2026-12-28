"""Tout ce qui décrit un chapitre, au même endroit : un fichier YAML par tome, dans data/<saga>/chapters/."""

from pathlib import Path
from typing import Any, Literal

import yaml
from pydantic import ConfigDict, field_validator

from app.series import EditionText, StrictModel

# Une version se nomme comme les fichiers de l'app : langue du texte, puis édition des noms.
Translation = Literal["fr-fr", "en-en"]


class ChapterTitle(StrictModel):
    """Le titre d'un chapitre. Celui de l'édition française est souvent encore inconnu."""

    en: str | None = None
    fr: str | None = None


class Summary(StrictModel):
    """Le résumé d'un chapitre.

    Eric écrit « fr-en » : en français, avec les noms de l'édition anglaise.
    Les deux autres versions en sont tirées, puis relues.
    """

    # En Python, un nom ne peut pas contenir de trait d'union : fr_en s'écrit « fr-en » dans le YAML.
    model_config = ConfigDict(alias_generator=lambda name: name.replace("_", "-"), populate_by_name=True)

    fr_en: str = ""
    # Ce qui arrive, une courte phrase par évènement : sert à retrouver le chapitre, jamais affiché.
    events: list[str] = []
    fr_fr: str = ""
    en_en: str = ""
    # Eric a fini d'écrire ce chapitre : il est prêt à traduire.
    done: bool = False
    # Les versions tirées d'un texte qui a changé depuis.
    outdated: list[Translation] = []

    def texts(self) -> dict[str, str]:
        return {"fr-en": self.fr_en, "fr-fr": self.fr_fr, "en-en": self.en_en}


class Chapter(StrictModel):
    """Une section d'un tome. Tout est facultatif."""

    title: ChapterTitle | None = None
    # La personne qui raconte, telle que le livre l'annonce.
    narrator: EditionText | None = None
    # Les ids des personnages nommés, présents ou non.
    characters: list[str] = []
    summary: Summary | None = None

    @field_validator("characters")
    @classmethod
    def refuse_repeated_characters(cls, characters: list[str]) -> list[str]:
        repeated = {character for character in characters if characters.count(character) > 1}
        if repeated:
            raise ValueError(f"personnage inscrit deux fois : {', '.join(sorted(repeated))}")
        return characters


def read_chapters(folder: Path, positions: list[str]) -> dict[str, Chapter]:
    """Tous les chapitres d'une saga, dans l'ordre de lecture : « rr:c1 » -> ce qu'on en sait."""
    chapters = {}
    for path in sorted((folder / "chapters").glob("*.yaml")):
        for section, content in _parse(path.read_text(encoding="utf-8")).items():
            position = f"{path.stem}:{section}"
            if position not in positions:
                raise ValueError(f"chapitres : position inconnue « {position} »")
            chapters[position] = Chapter.model_validate(content)
    return {position: chapters[position] for position in positions if position in chapters}


def read_episodes(folder: Path, positions: list[str]) -> dict[str, Chapter]:
    """Les présences d'une série télé, dans l'ordre : « s01e01 » -> les personnages qui comptent dans l'épisode."""
    episodes = {}
    for path in sorted((folder / "appearances").glob("*.yaml")):
        for position, characters in _parse(path.read_text(encoding="utf-8")).items():
            if position not in positions or not position.startswith(path.stem):
                raise ValueError(f"{path.name} : épisode inconnu « {position} »")
            episodes[position] = Chapter(characters=characters)
    return {position: episodes[position] for position in positions if position in episodes}


def write_book(folder: Path, book_id: str, chapters: dict[str, Chapter]) -> None:
    """Réécrit le fichier d'un tome. Les commentaires du haut sont gardés, ceux entre les chapitres sont perdus."""
    path = folder / "chapters" / f"{book_id}.yaml"
    content = {}
    for position, chapter in chapters.items():
        if position.startswith(f"{book_id}:"):
            fields = _filled(chapter)
            if fields:
                content[position.split(":")[1]] = fields

    text = _header(path)
    for section, fields in content.items():
        text += yaml.dump({section: fields}, Dumper=_Dumper, allow_unicode=True, sort_keys=False, width=100)
    # Relu avant de remplacer le vrai fichier : on ne veut jamais perdre ce qu'un chapitre contenait déjà.
    if _parse(text) != content:
        raise ValueError(f"{path.name} : le texte à écrire ne redonne pas les mêmes données, rien n'a été enregistré")

    path.parent.mkdir(exist_ok=True)
    # On écrit à côté, puis on remplace : une panne au milieu n'abime pas le fichier.
    temporary = path.with_suffix(".tmp")
    temporary.write_text(text, encoding="utf-8")
    temporary.replace(path)


def _filled(chapter: Chapter) -> dict[str, Any]:
    """Les champs remplis seulement, à tous les niveaux."""

    def clean(value: Any) -> Any:
        if isinstance(value, dict):
            return {name: kept for name, item in value.items() if (kept := clean(item))}
        return value

    return clean(chapter.model_dump(by_alias=True))


def _header(path: Path) -> str:
    """Les commentaires en tête du fichier."""
    lines = path.read_text(encoding="utf-8").splitlines(keepends=True) if path.exists() else []
    header = ""
    for line in lines:
        if not line.startswith("#"):
            break
        header += line
    return header


class _Loader(yaml.SafeLoader):
    """Refuse un chapitre écrit deux fois : YAML garderait le dernier, sans rien dire."""

    def construct_mapping(self, node: yaml.MappingNode, deep: bool = False) -> dict:
        keys = [self.construct_object(key, deep=True) for key, _ in node.value]
        for key in keys:
            if keys.count(key) > 1:
                raise ValueError(f"« {key} » est écrit deux fois, près de la ligne {node.start_mark.line + 1}")
        return super().construct_mapping(node, deep)


def _parse(text: str) -> dict[str, Any]:
    return yaml.load(text, Loader=_Loader) or {}


class _Dumper(yaml.SafeDumper):
    """Un texte de plusieurs paragraphes est écrit tel quel, et une liste d'ids sur une ligne : plus facile à relire."""


def _represent_text(dumper: yaml.Dumper, text: str) -> yaml.Node:
    return dumper.represent_scalar("tag:yaml.org,2002:str", text, style="|" if "\n" in text else None)


def _represent_list(dumper: yaml.Dumper, items: list) -> yaml.Node:
    is_ids = all(isinstance(item, str) and " " not in item for item in items)
    return dumper.represent_sequence("tag:yaml.org,2002:seq", items, flow_style=is_ids)


_Dumper.add_representer(str, _represent_text)
_Dumper.add_representer(list, _represent_list)
