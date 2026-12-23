"""Modèles d'une série : ses tomes et leurs sections."""

from pydantic import BaseModel


class Book(BaseModel):
    """Un tome, tel que déclaré dans series.yaml."""

    id: str
    opening: list[str] = []
    prologue: bool = False
    chapters: int = 0
    epilogue: bool = False
