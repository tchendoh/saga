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
from app.series import in_edition

mcp = MCPServer("saga")
data = load_red_rising()

# Lu par Claude : comment écrire une position. Les tomes viennent de series.yaml.
BOOK_CODES = ", ".join(f"{book.id} ({in_edition(book.title, 'en')})" for book in data.series.books)
OPENINGS = ", ".join(f"{book.id}:{section}" for book in data.series.books for section in book.opening)
POSITION_FORMAT = (
    "Code du tome, deux-points, puis section : c10 pour le chapitre 10, p pour le prologue, "
    "e pour l'épilogue. Exemple : « rr:c10 ». Le code du tome seul place le lecteur au début du tome. "
    f"Tomes : {BOOK_CODES}. Sections d'ouverture particulières : {OPENINGS}."
)


@mcp.tool(annotations=ToolAnnotations(read_only_hint=True))
def get_character(
    name: Annotated[str, Field(description="Nom, prénom, surnom ou titre du personnage, tel que le lecteur l'a donné.")],
    position: Annotated[str, Field(description=f"Où le lecteur est rendu. {POSITION_FORMAT}")],
) -> dict[str, Any]:
    """Présente un personnage de Red Rising sans divulgâcher : seulement ce que le lecteur sait déjà à sa position.

    Utilise cet outil quand un lecteur demande qui est un personnage ou veut se le rappeler.
    Si le lecteur n'a pas dit où il est rendu, demande-le-lui : ne devine jamais sa position.
    Réponds seulement avec ce que l'outil retourne, sans rien ajouter de mémoire.
    Les fiches sont incomplètes : un champ vide veut dire que Saga n'a pas l'information,
    et non que le personnage n'a ni groupe, ni titre, ni relation.
    L'outil ne connait ni les lieux, ni les résumés de chapitres, ni les autres séries.
    """
    # « gs » tout court devient la première section de Golden Son.
    position = reader_start(position, data.series.books)
    if position not in data.positions:
        raise ToolError(f"La position « {position} » n'existe pas. {POSITION_FORMAT} Corrige-la et rappelle l'outil.")

    character_ids = find_characters(name, position, data)

    # Aucun : un personnage pas encore introduit et un nom inventé reçoivent la même réponse.
    if len(character_ids) == 0:
        raise ToolError(
            f"Aucun personnage de ce nom à cette position ({position}). "
            "Dis au lecteur que Saga ne trouve personne de ce nom, et propose-lui de vérifier l'orthographe "
            "et sa position. N'explique pas pourquoi : ne laisse entendre ni que ce personnage existe, "
            "ni qu'il apparaitra plus tard."
        )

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
