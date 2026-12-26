"""Les résumés de chapitres écrits pour Saga : un fichier YAML par tome, dans data/<saga>/summaries/."""

from collections.abc import Collection
from pathlib import Path
from typing import Literal

import yaml
from pydantic import ConfigDict

from app.series import StrictModel

HEADER = "# Résumés écrits pour Saga, avec l'éditeur : uv run python edit_summaries.py\n"


# Une version se nomme comme les fichiers de l'app : langue du texte, puis édition des noms.
Translation = Literal["fr-fr", "en-en"]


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


def read_summaries(folder: Path, positions: list[str]) -> dict[str, Summary]:
    """Tous les résumés d'une saga : « rr:c1 » -> son résumé."""
    summaries = {}
    for path in sorted((folder / "summaries").glob("*.yaml")):
        for section, texts in (yaml.safe_load(path.read_text(encoding="utf-8")) or {}).items():
            position = f"{path.stem}:{section}"
            if position not in positions:
                raise ValueError(f"résumés : position inconnue « {position} »")
            summaries[position] = Summary.model_validate(texts)
    return summaries


def find_outdated(before: Summary, after: Summary, confirmed: Collection[str] = ()) -> list[Translation]:
    """Les versions à mettre à jour, une fois « after » enregistré à la place de « before ».

    Une version devient périmée quand le texte d'Eric change sans elle.
    Elle ne l'est plus dès qu'on la modifie, ou qu'on confirme qu'elle est encore bonne.
    """
    old, new = before.texts(), after.texts()
    original_changed = old["fr-en"] != new["fr-en"]
    outdated: list[Translation] = []
    for version in ("fr-fr", "en-en"):
        untouched = new[version] and new[version] == old[version] and version not in confirmed
        if untouched and (original_changed or version in before.outdated):
            outdated.append(version)
    return outdated


def save_summary(
    folder: Path, positions: list[str], position: str, summary: Summary, confirmed: Collection[str] = ()
) -> Summary:
    """Enregistre un résumé et le retourne tel qu'enregistré. Vide, il est retiré du fichier.

    « confirmed » nomme les versions encore bonnes même si le texte d'Eric a changé.
    """
    if position not in positions or ":" not in position:
        raise ValueError(f"position inconnue « {position} »")
    book_id = position.split(":")[0]
    summaries = read_summaries(folder, positions)
    saved = Summary(
        fr_en=summary.fr_en.strip(),
        events=[event.strip() for event in summary.events if event.strip()],
        fr_fr=summary.fr_fr.strip(),
        en_en=summary.en_en.strip(),
        done=summary.done,
    )
    saved.outdated = find_outdated(summaries.get(position, Summary()), saved, confirmed)
    summaries[position] = saved

    # Toujours dans l'ordre de lecture, peu importe l'ordre d'écriture.
    content = {}
    for known in positions:
        known_summary = summaries.get(known)
        if known.startswith(f"{book_id}:") and known_summary:
            fields = {name: value for name, value in known_summary.model_dump(by_alias=True).items() if value}
            if fields:
                content[known.split(":")[1]] = fields

    path = folder / "summaries" / f"{book_id}.yaml"
    path.parent.mkdir(exist_ok=True)
    text = HEADER + (yaml.dump(content, Dumper=_Dumper, allow_unicode=True, sort_keys=False, width=100) if content else "")
    # On écrit à côté, puis on remplace : une panne au milieu n'abime pas le fichier.
    temporary = path.with_suffix(".tmp")
    temporary.write_text(text, encoding="utf-8")
    temporary.replace(path)
    return saved


class _Dumper(yaml.SafeDumper):
    """Écrit un texte de plusieurs paragraphes tel quel, plus facile à relire dans le YAML."""


def _represent_text(dumper: yaml.Dumper, text: str) -> yaml.Node:
    return dumper.represent_scalar("tag:yaml.org,2002:str", text, style="|" if "\n" in text else None)


_Dumper.add_representer(str, _represent_text)
