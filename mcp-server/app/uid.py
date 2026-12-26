"""L'identifiant unique d'une fiche : il ne dit rien du personnage et ne change jamais."""

import secrets

LETTERS = "abcdefghjkmnpqrstuvwxyz"
DIGITS = "23456789"


def new_uid() -> str:
    """Un code au hasard, par exemple « k7m2xq9d ». Il commence par une lettre pour que YAML le lise comme du texte."""
    return secrets.choice(LETTERS) + "".join(secrets.choice(LETTERS + DIGITS) for _ in range(7))
