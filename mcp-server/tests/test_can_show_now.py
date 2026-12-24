"""Ce qu'on montre pendant le chapitre où un personnage apparait (voir docs/rules.md)."""

from app.visibility import can_show_now


def test_name_is_shown_in_the_chapter_where_the_character_appears():
    assert can_show_now("names", since="rr:c1", introduced="rr:c1") is True


def test_title_is_shown_in_the_chapter_where_the_character_appears():
    assert can_show_now("titles", since="rr:c1", introduced="rr:c1") is True


def test_death_always_waits():
    assert can_show_now("death", since="rr:c1", introduced="rr:c1") is False


def test_fact_waits():
    assert can_show_now("facts", since="rr:c1", introduced="rr:c1") is False


def test_name_learned_later_waits():
    assert can_show_now("names", since="rr:c30", introduced="rr:c1") is False


def test_unknown_type_waits():
    assert can_show_now("scars", since="rr:c1", introduced="rr:c1") is False
