"""Les résumés de chapitres écrits pour Saga : un fichier YAML par tome, dans data/<saga>/summaries/."""

from pathlib import Path

import yaml

from app.series import StrictModel

HEADER = "# Résumés écrits pour Saga, avec l'éditeur : uv run python edit_summaries.py\n"


class Summary(StrictModel):
    """Le résumé d'un chapitre. Il peut n'exister d'abord que dans une langue."""

    fr: str = ""
    en: str = ""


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


def save_summary(folder: Path, positions: list[str], position: str, summary: Summary) -> None:
    """Enregistre un résumé. S'il est vide dans les deux langues, il est retiré du fichier."""
    if position not in positions or ":" not in position:
        raise ValueError(f"position inconnue « {position} »")
    book_id = position.split(":")[0]
    summaries = read_summaries(folder, positions)
    summaries[position] = Summary(fr=summary.fr.strip(), en=summary.en.strip())

    # Toujours dans l'ordre de lecture, peu importe l'ordre d'écriture.
    content = {}
    for known in positions:
        saved = summaries.get(known)
        if known.startswith(f"{book_id}:") and saved and (saved.fr or saved.en):
            content[known.split(":")[1]] = {language: text for language, text in saved.model_dump().items() if text}

    path = folder / "summaries" / f"{book_id}.yaml"
    path.parent.mkdir(exist_ok=True)
    text = HEADER + (yaml.dump(content, Dumper=_Dumper, allow_unicode=True, sort_keys=False, width=100) if content else "")
    # On écrit à côté, puis on remplace : une panne au milieu n'abime pas le fichier.
    temporary = path.with_suffix(".tmp")
    temporary.write_text(text, encoding="utf-8")
    temporary.replace(path)


class _Dumper(yaml.SafeDumper):
    """Écrit un texte de plusieurs paragraphes tel quel, plus facile à relire dans le YAML."""


def _represent_text(dumper: yaml.Dumper, text: str) -> yaml.Node:
    return dumper.represent_scalar("tag:yaml.org,2002:str", text, style="|" if "\n" in text else None)


_Dumper.add_representer(str, _represent_text)
