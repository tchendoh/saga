"""Un lecteur qui donne seulement le livre est placé à sa première section."""

from app.positions import reader_start
from app.series import Book

BOOKS = [
    Book(id="rr", chapters=3),
    Book(id="gs", prologue=True, chapters=3),
    Book(id="da", opening=["sovereign"], prologue=True, chapters=3),
    Book(id="new"),
]


def test_book_with_a_prologue_starts_at_the_prologue():
    assert reader_start("gs", BOOKS) == "gs:p"


def test_book_without_a_prologue_starts_at_chapter_1():
    assert reader_start("rr", BOOKS) == "rr:c1"


def test_book_with_an_opening_section_starts_there():
    assert reader_start("da", BOOKS) == "da:sovereign"


def test_chapter_does_not_change():
    assert reader_start("gs:c2", BOOKS) == "gs:c2"


def test_book_without_sections_does_not_change():
    assert reader_start("new", BOOKS) == "new"


def test_season_alone_is_not_replaced_by_an_episode():
    assert reader_start("s03", [Book(id="s03", episodes=10)]) == "s03"
