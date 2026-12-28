"""Modèles d'une série : ses tomes, ses couleurs, ses groupes et ses termes."""

import re
from typing import Literal

from pydantic import BaseModel, ConfigDict, field_validator

Edition = Literal["en", "fr"]
Language = Literal["fr", "en"]


class StrictModel(BaseModel):
    """Refuse un champ inconnu : une faute de frappe dans une fiche devient une erreur."""

    model_config = ConfigDict(extra="forbid")


class BothLanguages(StrictModel):
    """Un texte présent en français et en anglais."""

    fr: str
    en: str


# Un nom ou un titre : un simple texte s'il est identique dans toutes les éditions.
EditionText = str | BothLanguages


def in_edition(text: EditionText, edition: Edition) -> str:
    """Le texte dans l'édition lue."""
    if isinstance(text, str):
        return text
    return getattr(text, edition)


class Book(StrictModel):
    """Un tome, tel que déclaré dans series.yaml."""

    id: str
    title: EditionText = ""
    opening: list[str] = []
    prologue: bool = False
    chapters: int = 0
    epilogue: bool = False
    episodes: int = 0

    @field_validator("opening")
    @classmethod
    def refuse_reserved_codes(cls, opening: list[str]) -> list[str]:
        """p, e et c<n> désignent déjà le prologue, l'épilogue et les chapitres."""
        for section in opening:
            if re.fullmatch(r"p|e|c\d+", section):
                raise ValueError(f"section d'ouverture « {section} » : code réservé")
        return opening


class ChapterTitle(StrictModel):
    """Le titre d'un chapitre. Celui de l'édition française est souvent encore inconnu."""

    en: str | None = None
    fr: str | None = None


class Chapter(StrictModel):
    """Ce que le livre annonce en tête d'une section : son titre et la personne qui raconte."""

    title: ChapterTitle | None = None
    narrator: EditionText | None = None


class Color(StrictModel):
    id: str
    name: EditionText
    hex: str
    # La matière que la caste évoque : métal poli (des rayons), métal satiné (une lueur) ou verre noir (une ombre). Mate sinon.
    finish: Literal["polished", "satin", "glass"] | None = None
    particle: EditionText | None = None


class GroupKind(StrictModel):
    """Une sorte de groupe, propre à la saga : Maison, Camp, Peuple…"""

    id: str
    label: BothLanguages
    # Le titre de la page qui liste ces groupes.
    plural: BothLanguages
    # Ce que c'est, en général. Sans date : le texte doit être vrai et sans divulgâcheur dès le début de la saga.
    description: BothLanguages | None = None
    # Le cadre de ces appartenances, par exemple « À l'Institut ».
    context: BothLanguages | None = None
    # Dernière position où elles sont actuelles. Une fiche peut préciser sa propre fin.
    until: str | None = None


class Group(StrictModel):
    id: str
    name: EditionText
    kind: str
    hex: str | None = None


class Term(StrictModel):
    id: str
    name: EditionText


class Series(StrictModel):
    """Le contenu de series.yaml."""

    id: str
    title: EditionText
    author: str
    medium: Literal["books", "tv"] = "books"
    books: list[Book]
    colors: list[Color] = []
    groups: list[Group] = []
    groupKinds: list[GroupKind] = []
    # Pour l'ancien site seulement.
    groupLabels: dict[str, BothLanguages] = {}
    terms: list[Term] = []
