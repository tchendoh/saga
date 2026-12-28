"""Ordre des positions dans une série (voir docs/rules.md et docs/data.md)."""

from app.positions import book_positions, series_positions
from app.series import Book


def test_book_without_sections_has_only_its_start():
    assert book_positions(Book(id="rr")) == ["rr"]


def test_chapters_follow_the_start_of_the_book():
    assert book_positions(Book(id="rr", chapters=3)) == ["rr", "rr:c1", "rr:c2", "rr:c3"]


def test_chapter_10_comes_after_chapter_9():
    positions = book_positions(Book(id="rr", chapters=10))
    assert positions.index("rr:c9") < positions.index("rr:c10")


def test_prologue_comes_before_chapters_and_epilogue_after():
    book = Book(id="gs", prologue=True, chapters=2, epilogue=True)
    assert book_positions(book) == ["gs", "gs:p", "gs:c1", "gs:c2", "gs:e"]


def test_opening_sections_come_before_the_prologue():
    book = Book(id="da", opening=["sovereign"], prologue=True, chapters=1)
    assert book_positions(book) == ["da", "da:sovereign", "da:p", "da:c1"]


# Série complète


def test_books_follow_each_other_in_reading_order():
    books = [Book(id="rr", chapters=2), Book(id="gs", prologue=True, chapters=1)]
    assert series_positions(books) == ["rr", "rr:c1", "rr:c2", "gs", "gs:p", "gs:c1"]


def test_series_without_books_has_no_positions():
    assert series_positions([]) == []


def test_season_is_a_list_of_episodes():
    """La saison seule n'est pas une position : on choisit le dernier épisode vu."""
    assert book_positions(Book(id="s07", episodes=2)) == ["s07e01", "s07e02"]
    assert book_positions(Book(id="s01", episodes=10))[-1] == "s01e10"
