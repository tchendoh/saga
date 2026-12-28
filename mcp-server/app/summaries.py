"""Les résumés de chapitres écrits pour Saga, rangés avec le reste du chapitre (voir chapters.py)."""

from collections.abc import Collection
from pathlib import Path

from app.chapters import Chapter, Summary, Translation, read_chapters, write_book


def read_summaries(folder: Path, positions: list[str]) -> dict[str, Summary]:
    """Tous les résumés d'une saga : « rr:c1 » -> son résumé."""
    chapters = read_chapters(folder, positions)
    return {position: chapter.summary for position, chapter in chapters.items() if chapter.summary}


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
    """Enregistre un résumé et le retourne tel qu'enregistré. Le reste du chapitre ne change pas.

    « confirmed » nomme les versions encore bonnes même si le texte d'Eric a changé.
    """
    if position not in positions or ":" not in position:
        raise ValueError(f"position inconnue « {position} »")
    chapters = read_chapters(folder, positions)
    chapter = chapters.get(position, Chapter())
    saved = Summary(
        fr_en=summary.fr_en.strip(),
        events=[event.strip() for event in summary.events if event.strip()],
        fr_fr=summary.fr_fr.strip(),
        en_en=summary.en_en.strip(),
        done=summary.done,
    )
    saved.outdated = find_outdated(chapter.summary or Summary(), saved, confirmed)
    chapters[position] = chapter.model_copy(update={"summary": saved})
    # Toujours dans l'ordre de lecture, peu importe l'ordre d'écriture.
    ordered = {known: chapters[known] for known in positions if known in chapters}
    write_book(folder, position.split(":")[0], ordered)
    return saved
