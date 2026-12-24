"""Ce que le lecteur a le droit de voir, selon sa position."""


def is_reached(since: str, reader_position: str, positions: list[str]) -> bool:
    """Vrai si le lecteur a atteint le chapitre où l'information arrive."""
    since_index = positions.index(since)
    reader_position_index = positions.index(reader_position)
    return since_index <= reader_position_index

def is_passed(since: str, reader_position: str, positions: list[str]) -> bool:
    """Vrai si le lecteur a dépassé le chapitre où l'information arrive."""
    since_index = positions.index(since)
    reader_position_index = positions.index(reader_position)
    return since_index < reader_position_index

def is_visible(since: str, reader_position: str, positions: list[str], can_show_now: bool) -> bool:
    if can_show_now:
        return is_reached(since, reader_position, positions)
    return is_passed(since, reader_position, positions)
