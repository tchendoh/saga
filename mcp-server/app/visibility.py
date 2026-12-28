"""Ce que le lecteur a le droit de voir, selon sa position."""


SHOWN_ON_ARRIVAL = {"names", "aliases", "colors", "titles", "memberships"}
SHOWN_AFTER_ARRIVAL = {"relations", "facts", "death"}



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

def has_happened(since: str, reader_position: str, positions: list[str], medium: str) -> bool:
    """Vrai si ce qui arrive à cette position est derrière le lecteur.

    Un chapitre se choisit pendant qu'on le lit : il faut l'avoir dépassé.
    Un épisode se choisit une fois vu : tout ce qui s'y passe est connu.
    """
    if medium == "tv":
        return is_reached(since, reader_position, positions)
    return is_passed(since, reader_position, positions)

def can_show_now(info_type: str, since: str, introduced: str) -> bool:
    if info_type in SHOWN_ON_ARRIVAL and since == introduced:
        return True
    return False
    

def is_visible(since: str, reader_position: str, positions: list[str], can_show_now: bool) -> bool:
    """Vrai si l'information doit être affichée à ce moment-là."""
    if can_show_now:
        return is_reached(since, reader_position, positions)
    return is_passed(since, reader_position, positions)
