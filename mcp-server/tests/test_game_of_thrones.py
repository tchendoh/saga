"""Une série télé : positions par épisode, maisons, et ce qu'un épisode vu dévoile."""

import pytest

from app.chapters import read_episodes
from app.character import Character
from app.character_view import view_character
from app.loading import find_problems
from app.search import find_characters
from app.versions import app_content, search_names, version_content


@pytest.fixture
def with_future(game_of_thrones):
    """Deux personnages inventés : les vraies fiches n'ont encore ni lien, ni fait, ni mort."""
    paul = Character(
        id="paul",
        introduced="s01e02",
        names=[{"value": "Paul", "since": "s01e02"}, {"value": "Paul Stark", "since": "s01e05"}],
        memberships=[{"group": "stark", "since": "s01e02", "until": "s01e09"}],
        relations=[{"value": {"type": "sibling", "target": "anna"}, "since": "s01e02", "disproved": "s02e01"}],
        facts=[{"value": {"fr": "Fait", "en": "Fact"}, "since": "s01e02"}],
        death={"value": {"fr": "Mort", "en": "Dead"}, "since": "s01e10"},
    )
    anna = Character(id="anna", introduced="s01e02", names=[{"value": "Anna", "since": "s01e02"}])
    data = game_of_thrones.model_copy(update={"characters": {"paul": paul, "anna": anna}, "chapters": {}})
    assert find_problems(data) == []
    return data


def test_every_episode_is_a_position(game_of_thrones):
    assert len(game_of_thrones.positions) == 73
    assert game_of_thrones.positions[:2] == ["s01e01", "s01e02"]
    assert game_of_thrones.positions[-1] == "s08e06"


def test_introduction_is_deduced_from_the_episodes(game_of_thrones):
    """La fiche d'Arya ne dit pas où elle apparait."""
    assert game_of_thrones.characters["arya-stark"].introduced == "s01e01"


def test_house_comes_from_its_own_sheet(game_of_thrones):
    jon = view_character("jon-snow", "s01e01", game_of_thrones)
    assert [(group.name, group.label) for group in jon.groups] == [("Stark", "Maison")]


def test_watched_episode_shows_everything_it_reveals(with_future):
    paul = view_character("paul", "s01e02", with_future)
    assert (paul.name, paul.facts) == ("Paul", ["Fait"])
    assert [relation.name for relation in paul.relations] == ["Anna"]
    assert view_character("paul", "s01e05", with_future).name == "Paul Stark"
    assert view_character("paul", "s01e09", with_future).former_groups[0].name == "Stark"
    assert view_character("paul", "s01e10", with_future).death == "Mort"
    assert view_character("paul", "s02e01", with_future).relations[0].disproved


def test_nothing_is_shown_one_episode_too_early(with_future):
    assert view_character("paul", "s01e01", with_future) is None
    assert view_character("paul", "s01e04", with_future).name == "Paul"
    assert find_characters("Paul Stark", "s01e04", with_future) == []
    assert view_character("paul", "s01e08", with_future).former_groups == []
    assert view_character("paul", "s01e09", with_future).death is None
    assert not view_character("paul", "s01e10", with_future).relations[0].disproved


def test_app_file_gives_the_filtered_sheet_at_every_episode(game_of_thrones, with_future):
    for data in (game_of_thrones, with_future):
        for character in app_content(data, "fr", "en")["characters"]:
            by_start = {version["from"]: version for version in character["versions"]}
            assert next(iter(by_start)) == data.characters[character["id"]].introduced
            current = None
            for position in data.positions:
                current = by_start.get(position, current)
                shown = current and {field: value for field, value in current.items() if field != "from"}
                view = view_character(character["id"], position, data)
                names = search_names(character["id"], position, data)
                expected = view and {**version_content(view), "search_names": names}
                assert shown == expected, f"{character['id']} à {position}"


def test_dubbed_version_has_its_own_names(game_of_thrones):
    def names(edition):
        content = app_content(game_of_thrones, "fr", edition)
        return {character["id"]: character["versions"][-1]["name"] for character in content["characters"]}

    assert (names("en")["grey-worm"], names("fr")["grey-worm"]) == ("Grey Worm", "Ver Gris")


def test_group_declared_twice_is_a_problem(game_of_thrones):
    groups = [*game_of_thrones.series.groups, game_of_thrones.series.groups[0]]
    data = game_of_thrones.model_copy(update={"series": game_of_thrones.series.model_copy(update={"groups": groups})})
    assert find_problems(data) == [f"groupe {groups[0].id} : déclaré deux fois"]


def test_unknown_position_in_a_group_sheet_is_a_problem(game_of_thrones):
    groups = [
        group.model_copy(update={"introduced": "s09e01"}) if group.id == "stark" else group
        for group in game_of_thrones.series.groups
    ]
    data = game_of_thrones.model_copy(update={"series": game_of_thrones.series.model_copy(update={"groups": groups})})
    assert find_problems(data) == ["groupe stark : position inconnue « s09e01 »"]


def test_episode_in_the_wrong_season_file_is_refused(tmp_path):
    (tmp_path / "appearances").mkdir()
    (tmp_path / "appearances" / "s02.yaml").write_text("s01e01: [paul]\n", encoding="utf-8")
    with pytest.raises(ValueError, match="épisode inconnu"):
        read_episodes(tmp_path, ["s01e01", "s02e01"])


def test_saga_has_a_short_name(red_rising, game_of_thrones):
    assert app_content(red_rising, "fr", "en")["short"] == "RR"
    assert app_content(game_of_thrones, "fr", "en")["short"] == "GOT"


def test_season_title_follows_the_language_of_the_texts(game_of_thrones):
    """« Saison 1 » dans une app en français, même si on regarde la version originale."""
    assert app_content(game_of_thrones, "fr", "en")["books"][0]["title"] == "Saison 1"
    assert app_content(game_of_thrones, "en", "fr")["books"][0]["title"] == "Season 1"
