"""La fiche filtrée, sur Paul (inventé) et sur les vraies fiches de Red Rising."""

import pytest

from app.character import Character
from app.character_view import view_character
from tests.future import remove_future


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


def test_membership_ends_with_its_kind_unless_the_sheet_says_otherwise(red_rising):
    """La sorte « school-house » se termine avec rr:c44. Jean, lui, a quitté sa maison au chapitre 25."""

    def former_groups(membership, position):
        jean = Character.model_validate(
            {
                "id": "jean",
                "introduced": "rr:c20",
                "names": [{"value": "Jean", "since": "rr:c20"}],
                "memberships": [{"group": "mars", "since": "rr:c20", **membership}],
            }
        )
        data = red_rising.model_copy(update={"characters": {"jean": jean}})
        return [group.name for group in view_character("jean", position, data).former_groups]

    assert former_groups({}, "rr:c44") == []
    assert former_groups({}, "gs") == ["Mars"]
    assert former_groups({"until": "rr:c25"}, "rr:c26") == ["Mars"]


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
