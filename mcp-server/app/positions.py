"""Ordre des positions dans une série."""

from app.series import Book


def book_positions(book: Book) -> list[str]:
    """Toutes les positions d'un tome, dans l'ordre de lecture."""
    list_positions = [book.id] # le livre lui-même est la première position, si on avait rien lu encore
    if book.opening:
        for section in book.opening:
            list_positions.append(f"{book.id}:{section}")
    if book.prologue:
        list_positions.append(f"{book.id}:p")
    if book.chapters:
        for chapter in range(1, book.chapters + 1):
            list_positions.append(f"{book.id}:c{chapter}")
    if book.epilogue:
        list_positions.append(f"{book.id}:e")
    return list_positions


def series_positions(books: list[Book]) -> list[str]:
    """Toutes les positions d'une série, dans l'ordre de lecture."""
    list_positions = []
    for book in books:
        list_positions.extend(book_positions(book))
    return list_positions


def reader_start(reader_position: str, books: list[Book]) -> str:
    """Place un lecteur qui donne seulement le livre à la première section de ce livre."""
    for book in books:
        if book.id == reader_position:
            positions = book_positions(book)
            if len(positions) > 1:
                return positions[1]
    return reader_position
