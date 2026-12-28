"""Les fiches de groupe : les groupes qui ont des choses à dire, comme les maisons de Game of Thrones."""

from pathlib import Path

import yaml

from app.character import DatedText, Title
from app.series import Group


class GroupSheet(Group):
    """Un fichier de data/<saga>/groups/. Seuls le nom et la sorte sortent du serveur pour l'instant."""

    introduced: str | None = None
    region: str | None = None
    # La devise.
    words: list[DatedText] = []
    # Les sièges, qui peuvent être perdus (`until`), comme un titre.
    seats: list[Title] = []

    def labels(self) -> list[str]:
        """Toutes les positions citées dans la fiche."""
        labels = [entry.since for entry in [*self.words, *self.seats]]
        labels += [seat.until for seat in self.seats if seat.until and seat.until != "unknown"]
        return labels + ([self.introduced] if self.introduced else [])


def read_group_sheets(folder: Path) -> list[GroupSheet]:
    """Les fiches de groupe d'une saga. Une saga peut ne pas en avoir."""
    return [
        GroupSheet.model_validate(yaml.safe_load(path.read_text(encoding="utf-8")))
        for path in sorted((folder / "groups").glob("*.yaml"))
    ]
