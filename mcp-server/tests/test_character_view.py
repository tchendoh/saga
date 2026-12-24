"""La fiche filtrée, sur Paul (inventé) et sur les vraies fiches de Red Rising."""

import pytest

from app.character import Character
from app.character_view import view_character


@pytest.fixture
def with_paul(red_rising):
    """Paul apparait et meurt au chapitre 1 ; son vrai nom est révélé au chapitre 30."""
    paul = Character.model_validate(
        {
            "id": "paul",
            "introduced": "rr:c1",
            "names": [
                {"value": "Paul", "since": "rr:c1"},
                {"value": "Paul, fils du roi", "since": "rr:c30"},
            ],
            "titles": [{"value": "Lancer", "since": "rr:c1", "until": "rr:c10"}],
            "facts": [{"since": "rr:c1", "value": {"fr": "Il ment.", "en": "He lies."}}],
            "death": {"since": "rr:c1", "value": {"fr": "Tué.", "en": "Killed."}},
        }
    )
    return red_rising.model_copy(update={"characters": {**red_rising.characters, "paul": paul}})


def test_paul_has_a_name_but_no_death_in_his_first_chapter(with_paul):
    view = view_character("paul", "rr:c1", with_paul)
    assert (view.name, view.titles, view.is_new) == ("Paul", ["Lancer"], True)
    assert (view.facts, view.death) == ([], None)


def test_paul_is_dead_in_the_next_chapter(with_paul):
    view = view_character("paul", "rr:c2", with_paul)
    assert (view.facts, view.death, view.is_new) == (["Il ment."], "Tué.", False)


def test_name_learned_later_waits(with_paul):
    assert view_character("paul", "rr:c30", with_paul).name == "Paul"
    view = view_character("paul", "rr:c31", with_paul)
    assert (view.name, view.previous_names) == ("Paul, fils du roi", ["Paul"])


def test_title_that_ended_becomes_a_former_title(with_paul):
    assert view_character("paul", "rr:c10", with_paul).titles == ["Lancer"]
    view = view_character("paul", "rr:c11", with_paul)
    assert (view.titles, view.former_titles) == ([], ["Lancer"])


def test_character_not_introduced_looks_like_an_invented_one(with_paul):
    assert view_character("paul", "rr:p", with_paul) is None
    assert view_character("nobody", "rr:p", with_paul) is None


def test_eo_is_dead_only_after_chapter_6(red_rising):
    assert view_character("eo", "rr:c6", red_rising).death is None
    assert view_character("eo", "rr:c7", red_rising).death is not None


def test_nothing_from_the_future_changes_any_real_sheet(red_rising):
    """La preuve générale : effacer tout le futur des données ne change aucune fiche affichée."""
    for index, reader_position in enumerate(red_rising.positions):
        without_future = remove_future(red_rising, index)
        for character_id in red_rising.characters:
            shown = view_character(character_id, reader_position, red_rising)
            assert shown == view_character(character_id, reader_position, without_future), (
                f"{character_id} à {reader_position}"
            )


def remove_future(data, reader_index):
    """Les données telles qu'elles seraient si la suite de l'histoire n'était pas écrite."""
    rank = {position: index for index, position in enumerate(data.positions)}

    def is_future(label):
        return rank[label] > reader_index

    known = {id for id, character in data.characters.items() if not is_future(character.introduced)}
    characters = {}
    for id in known:
        character = data.characters[id]
        update = {}
        for field in ("names", "aliases", "colors", "roles", "memberships", "titles", "relations", "facts"):
            entries = [entry for entry in getattr(character, field) if not is_future(entry.since)]
            if field == "relations":
                entries = [entry for entry in entries if entry.value.target in known]
            for date in ("until", "disproved"):
                entries = [
                    entry.model_copy(update={date: None})
                    if getattr(entry, date, None) not in (None, "unknown") and is_future(getattr(entry, date))
                    else entry
                    for entry in entries
                ]
            update[field] = entries
        if character.death and is_future(character.death.since):
            update["death"] = None
        characters[id] = character.model_copy(update=update)
    return data.model_copy(update={"characters": characters})
