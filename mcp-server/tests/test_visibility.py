"""Règles de visibilité (voir docs/rules.md)."""

from app.positions import series_positions
from app.series import Book
from app.visibility import is_passed, is_reached, is_visible

POSITIONS = series_positions([Book(id="rr", chapters=12), Book(id="gs", chapters=5)])


# Chapitre dépassé


def test_chapter_being_read_is_not_passed():
    assert is_passed("rr:c6", "rr:c6", POSITIONS) is False


def test_chapter_is_passed_from_the_next_one():
    assert is_passed("rr:c6", "rr:c7", POSITIONS) is True


def test_future_chapter_is_not_passed():
    assert is_passed("rr:c6", "rr:c2", POSITIONS) is False


def test_chapter_9_is_passed_at_chapter_10():
    assert is_passed("rr:c9", "rr:c10", POSITIONS) is True


def test_previous_book_is_passed_in_the_next_one():
    assert is_passed("rr:c12", "gs:c1", POSITIONS) is True


# Chapitre atteint


def test_chapter_being_read_is_reached():
    assert is_reached("rr:c6", "rr:c6", POSITIONS) is True


def test_past_chapter_is_reached():
    assert is_reached("rr:c6", "rr:c7", POSITIONS) is True


def test_future_chapter_is_not_reached():
    assert is_reached("rr:c6", "rr:c2", POSITIONS) is False


# Information visible : Paul apparait et meurt au chapitre 1


def test_name_is_visible_while_reading_the_chapter():
    assert is_visible("rr:c1", "rr:c1", POSITIONS, can_show_now=True) is True


def test_death_waits_for_the_next_chapter():
    assert is_visible("rr:c1", "rr:c1", POSITIONS, can_show_now=False) is False
    assert is_visible("rr:c1", "rr:c2", POSITIONS, can_show_now=False) is True


def test_future_information_is_hidden_even_if_it_can_show_now():
    assert is_visible("rr:c6", "rr:c2", POSITIONS, can_show_now=True) is False


# Information datée du livre seul


def test_book_information_is_visible_from_its_first_chapter():
    assert is_visible("gs", "gs:c1", POSITIONS, can_show_now=False) is True


def test_book_information_is_hidden_before_the_book():
    assert is_visible("gs", "rr:c12", POSITIONS, can_show_now=False) is False
