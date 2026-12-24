"""Recherche par nom, sans révéler les noms à venir."""

from app.search import all_editions, find_characters, normalize
from tests.future import remove_future


def test_first_name_finds_the_character(red_rising):
    assert find_characters("Eo", "rr:c5", red_rising) == ["eo"]


def test_accents_and_case_are_ignored(red_rising):
    assert find_characters("  ÉO ", "rr:c5", red_rising) == ["eo"]


def test_part_of_a_word_is_enough_when_nothing_else_matches(red_rising):
    assert "darrow" in find_characters("Darr", "rr:c5", red_rising)


def test_name_learned_later_is_not_found_before(red_rising):
    """Darrow devient « Darrow au Andromedus » au chapitre 14."""
    assert find_characters("Darrow au Andromedus", "rr:c14", red_rising) == []
    assert find_characters("Darrow au Andromedus", "rr:c15", red_rising) == ["darrow"]


def test_hidden_name_and_invented_name_give_the_same_answer(red_rising):
    assert find_characters("Sevro", "rr:p", red_rising) == find_characters("Zorglub", "rr:p", red_rising) == []


def test_empty_query_finds_nobody(red_rising):
    assert find_characters("  ", "rr:c5", red_rising) == []


def test_nothing_from_the_future_changes_a_search(red_rising):
    """Chercher chacun des noms de la série donne le même résultat, que la suite soit écrite ou non."""
    queries = {
        normalize(text)
        for character in red_rising.characters.values()
        for entry in [*character.names, *character.aliases, *character.titles]
        for text in all_editions(entry.value)
    }
    for index in range(0, len(red_rising.positions), 40):
        reader_position = red_rising.positions[index]
        without_future = remove_future(red_rising, index)
        for query in queries:
            found = find_characters(query, reader_position, red_rising)
            assert set(found) == set(find_characters(query, reader_position, without_future)), reader_position
