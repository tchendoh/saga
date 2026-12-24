"""Recherche d'un personnage par nom, parmi les seuls noms que le lecteur connait."""

import unicodedata

from app.character import Character
from app.character_view import visible_entries
from app.loading import SeriesData
from app.series import EditionText
from app.visibility import is_reached


def find_characters(query: str, reader_position: str, data: SeriesData) -> list[str]:
    """Les id des personnages trouvés, le meilleur résultat en premier.

    Un nom caché et un nom inventé donnent la même réponse : une liste vide.
    """
    searched = normalize(query)
    if not searched:
        return []

    exact, by_word, partial = [], [], []
    for character in data.characters.values():
        if not is_reached(character.introduced, reader_position, data.positions):
            continue
        names = known_names(character, reader_position, data.positions)
        if searched in names:
            exact.append(character.id)
        elif any(set(searched.split()) <= set(name.split()) for name in names):
            by_word.append(character.id)
        elif any(searched in name for name in names):
            partial.append(character.id)

    # Un bout de mot ne sert que si rien d'autre ne correspond : « Eo » ne doit pas trouver « Leo ».
    return exact + by_word or partial


def known_names(character: Character, reader_position: str, positions: list[str]) -> list[str]:
    """Noms, surnoms et titres visibles, dans toutes les éditions, prêts à comparer."""
    entries = [
        *visible_entries("names", character.names, character, reader_position, positions),
        *visible_entries("aliases", character.aliases, character, reader_position, positions),
        *[
            title
            for title in visible_entries("titles", character.titles, character, reader_position, positions)
            if title.until != "unknown"
        ],
    ]
    return [normalize(text) for entry in entries for text in all_editions(entry.value)]


def all_editions(text: EditionText) -> list[str]:
    if isinstance(text, str):
        return [text]
    return [text.en, text.fr]


def normalize(text: str) -> str:
    """En minuscules, sans accents ni espaces en trop : « Éo » trouve « eo »."""
    decomposed = unicodedata.normalize("NFD", text)
    without_accents = "".join(letter for letter in decomposed if not unicodedata.combining(letter))
    return " ".join(without_accents.lower().replace("’", "'").split())
