"""Ce que le lecteur a le droit de voir, selon sa position."""


def is_visible(since: str, reader_position: str, positions: list[str]) -> bool:
    """Vrai si le lecteur a dépassé le chapitre où l'information arrive."""
    since_index = positions.index(since)
    reader_position_index = positions.index(reader_position)
    return since_index < reader_position_index
