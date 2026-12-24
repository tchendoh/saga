"""Règles de visibilité (voir docs/rules.md)."""

from app.positions import series_positions
from app.series import Book
from app.visibility import is_visible

POSITIONS = series_positions([Book(id="rr", chapters=12), Book(id="gs", chapters=5)])


# Livres : une information datée d'un chapitre


def test_information_is_hidden_while_reading_its_chapter():
    assert is_visible("rr:c6", "rr:c6", POSITIONS) is False


def test_information_is_visible_from_the_next_chapter():
    assert is_visible("rr:c6", "rr:c7", POSITIONS) is True


def test_future_information_is_hidden():
    assert is_visible("rr:c6", "rr:c2", POSITIONS) is False


def test_chapter_9_is_visible_at_chapter_10():
    assert is_visible("rr:c9", "rr:c10", POSITIONS) is True


def test_previous_book_is_visible_in_the_next_one():
    assert is_visible("rr:c12", "gs:c1", POSITIONS) is True
