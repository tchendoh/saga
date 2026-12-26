"""Modèle d'une fiche de personnage (voir docs/data.md)."""

from typing import Literal

from pydantic import Field, model_validator

from app.series import BothLanguages, EditionText, StrictModel


class Dated(StrictModel):
    """Une information datée : `since` dit où elle arrive dans l'histoire."""

    since: str


class Ranged(Dated):
    """Un lien qui peut prendre fin. `until: unknown` : la fin n'est pas encore datée."""

    until: str | None = None


class DatedText(Dated):
    value: EditionText


class DatedColor(Dated):
    value: str


class DatedRole(Dated):
    value: Literal["protagonist", "narrator"]


class Title(Ranged):
    value: EditionText


class Membership(Ranged):
    group: str
    how: str | None = None


class RelationTarget(StrictModel):
    type: Literal["spouse", "parent", "child", "sibling", "mentor", "student"]
    target: str


class Relation(Ranged):
    value: RelationTarget
    disproved: str | None = None


class FactText(StrictModel):
    fr: str | None = None
    en: str | None = None


class Fact(Dated):
    value: FactText
    draft: bool = False

    @model_validator(mode="after")
    def check_languages(self) -> "Fact":
        """Un brouillon peut n'exister qu'en une langue, un fait réécrit doit avoir les deux."""
        texts = [self.value.fr, self.value.en]
        if not any(texts) or (not self.draft and not all(texts)):
            raise ValueError("un fait doit être écrit en français et en anglais, sauf un brouillon")
        return self


class Death(Dated):
    value: BothLanguages


class Portrait(StrictModel):
    file: str
    x: float
    y: float
    ratio: float


class Character(StrictModel):
    # Lisible, pour écrire les données. Il peut changer.
    id: str
    # Constant, pour l'app. Obligatoire dans une fiche : vérifié par find_uid_problems (loading.py).
    uid: str = Field(default="", pattern=r"^[a-z][a-z0-9]{7}$")
    # Peut manquer dans la fiche : il est alors déduit des présences (voir loading.py).
    introduced: str = ""
    names: list[DatedText]
    aliases: list[DatedText] = []
    colors: list[DatedColor] = []
    gender: Literal["f", "m"] | None = None
    roles: list[DatedRole] = []
    memberships: list[Membership] = []
    titles: list[Title] = []
    relations: list[Relation] = []
    facts: list[Fact] = []
    death: Death | None = None
    portrait: Portrait | None = None
    legacy: bool = False
