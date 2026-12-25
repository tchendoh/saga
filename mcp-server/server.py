"""Serveur MCP de Saga : compagnon de séries/livres sans divulgâcheur."""

from typing import Annotated, Any

from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError
from mcp.types import ToolAnnotations
from pydantic import Field

from app.character_view import view_character
from app.loading import load_red_rising
from app.positions import reader_start
from app.search import find_characters

mcp = MCPServer("saga")
data = load_red_rising()


@mcp.tool(annotations=ToolAnnotations(read_only_hint=True))
def get_character(
    name: Annotated[str, Field(description="Le nom d'un personnage.")],
    position: Annotated[str, Field(description="Où le lecteur est rendu, par exemple « rr:c10 ».")],
) -> dict[str, Any]:
    """Trouve le personnage dont on parle à cette position dans la saga."""
    # « gs » tout court devient la première section de Golden Son.
    position = reader_start(position, data.series.books)
    character_ids = find_characters(name, position, data)

    # Aucun : un personnage pas encore introduit et un nom inventé reçoivent la même réponse.
    if len(character_ids) == 0:
        raise ToolError(f"Aucun personnage de ce nom à cette position ({position}).")

    characters = [view_character(character_id, position, data) for character_id in character_ids]

    # Plusieurs : leurs noms seulement. Un id pourrait trahir un nom que le lecteur ne connait pas encore.
    if len(characters) > 1:
        return {
            "reader_position": position,
            "message": "Plusieurs personnages correspondent. Demande au lecteur duquel il parle.",
            "names": [character.name for character in characters],
        }

    # Un seul : sa fiche.
    return characters[0].model_dump()


if __name__ == "__main__":
    mcp.run()
