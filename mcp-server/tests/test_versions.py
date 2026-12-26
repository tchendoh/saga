"""Le fichier de l'app iOS."""

import pytest

from app.character_view import view_character
from app.versions import app_content, character_content, character_versions, search_names, version_content, with_release


@pytest.fixture(scope="module")
def content(red_rising):
    return app_content(red_rising, "fr", "en")


@pytest.fixture(scope="module")
def versions(content):
    return {character["id"]: character["versions"] for character in content["characters"]}


def test_last_version_reached_is_always_the_filtered_sheet(red_rising, versions):
    """La règle de l'app donne la même fiche que le filtre, pour tous les personnages à toutes les positions."""
    for character_id, character_versions in versions.items():
        by_start = {version["from"]: version for version in character_versions}
        current = None
        for position in red_rising.positions:
            current = by_start.get(position, current)
            shown = current and {field: value for field, value in current.items() if field != "from"}
            view = view_character(character_id, position, red_rising)
            expected = view and {
                **version_content(view),
                "search_names": search_names(character_id, position, red_rising),
            }
            assert shown == expected, f"{character_id} à {position}"


def test_first_version_is_where_the_character_appears(red_rising, versions):
    """C'est ce qui permet à l'app d'afficher « Nouveau personnage » sans autre donnée."""
    for character_id, character_versions in versions.items():
        assert character_versions[0]["from"] == red_rising.characters[character_id].introduced


def test_sevro_changes_only_when_the_reader_learns_something(versions):
    assert [version["from"] for version in versions["sevro"]][:3] == ["rr:c16", "rr:c22", "gs:p"]
    assert versions["sevro"][1]["groups"] == [{"name": "Mars", "kind": "school-house"}]


def test_relation_gives_the_id_and_the_known_name(versions):
    assert versions["darrow"][0]["relations"] == [{"type": "spouse", "id": "eo", "name": "Eo of Lykos"}]


def test_release_grows_only_when_the_content_changes():
    first = with_release({"series": "x"}, None)
    assert first["release"] == 1
    assert with_release({"series": "x"}, first) == first
    assert with_release({"series": "y"}, first)["release"] == 2


def test_language_changes_descriptions_and_edition_changes_names(red_rising):
    def first(language, edition):
        return character_versions("sevro", red_rising, language, edition)[0]

    assert first("fr", "en")["facts"] == ["Élève de l'Institut, petit, sauvage et imprévisible."]
    assert first("en", "en")["facts"] == ["Institute student, small, feral and unpredictable."]
    assert first("fr", "en")["color"] == first("en", "en")["color"] == "Gold"
    assert first("fr", "fr")["color"] == first("en", "fr")["color"] != "Gold"


def test_search_finds_the_names_of_both_editions(red_rising):
    """Un surnom traduit se trouve quelle que soit l'édition lue."""
    english = character_versions("darrow", red_rising, "fr", "en")
    french = character_versions("darrow", red_rising, "fr", "fr")
    for one, other in zip(english, french, strict=True):
        assert one["search_names"] == other["search_names"]


def test_gender_is_given_once_per_character(red_rising):
    assert character_content("sevro", red_rising, "fr", "en")["gender"] == "m"
