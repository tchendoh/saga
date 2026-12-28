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
    assert [version["from"] for version in versions["sevro"]][:4] == ["rr:c16", "rr:c22", "gs", "gs:p"]
    assert versions["sevro"][1]["groups"] == [{"id": "mars", "name": "Mars", "kind": "school-house"}]


def test_institute_house_becomes_a_former_group_after_the_institute(versions):
    mars = {"id": "mars", "name": "Mars", "kind": "school-house"}
    golden_son = next(version for version in versions["sevro"] if version["from"] == "gs:p")
    assert [group["name"] for group in golden_son["groups"]] == ["Barca"]
    assert golden_son["former_groups"] == [mars]


def test_every_color_of_a_sheet_has_a_hex_value(content):
    known = {color["name"] for color in content["colors"]}
    used = {version["color"] for character in content["characters"] for version in character["versions"]}
    assert used <= known


def test_castes_named_after_a_material_have_its_finish(content):
    finishes = {color["name"]: color["finish"] for color in content["colors"] if "finish" in color}
    assert finishes == {"Gold": "polished", "Silver": "satin", "Copper": "satin", "Obsidian": "glass"}


def test_colors_carry_the_particle_of_their_names(content):
    particles = {color["name"]: color["particle"] for color in content["colors"] if "particle" in color}
    assert particles == {"Gold": "au", "Red": "of", "Silver": "ag", "Copper": "cu"}


def test_group_kinds_come_with_their_labels(content):
    kinds = {kind["id"]: kind for kind in content["group_kinds"]}
    house = kinds["school-house"]
    assert (house["label"], house["plural"], house["context"]) == ("Maison", "Maisons", "À l'Institut")
    assert all(kind["description"] for kind in content["group_kinds"])
    assert (content["title"], content["medium"]) == ("Red Rising", "books")


def test_books_have_a_short_name_for_the_app_button(content):
    shorts = [book["short"] for book in content["books"]]
    assert shorts == ["RR", "GS", "MS", "IG", "DA", "LB"]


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


def test_chapters_carry_their_title_and_narrator(content):
    assert content["chapters"]["gs:c21"] == {"title": "Stains", "narrator": "Darrow"}
    assert content["chapters"]["ig:c4"] == {"narrator": "Lyria"}


def test_an_unknown_french_title_is_left_out(red_rising):
    french = app_content(red_rising, "fr", "fr")["chapters"]
    assert french["gs:c21"] == {"narrator": "Darrow"}


def test_narrators_match_the_character_sheets(red_rising):
    """Le rôle « narrateur » d'une fiche commence au premier chapitre que le personnage raconte."""
    firsts = {}
    for position in red_rising.positions:
        chapter = red_rising.chapters.get(position)
        if chapter and chapter.narrator:
            firsts.setdefault(chapter.narrator, position)
    roles = {
        role.since: character.id
        for character in red_rising.characters.values()
        for role in character.roles
        if role.value == "narrator"
    }
    for narrator, position in firsts.items():
        if narrator != "Darrow":
            assert roles.get(position) == narrator.lower()
