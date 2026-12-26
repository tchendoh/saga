"""Tests des outils MCP, appelés comme le ferait Claude."""

import asyncio

import pytest
from mcp.server.mcpserver.exceptions import ToolError

from server import data, mcp


def call_get_character(name: str, position: str) -> dict:
    result = asyncio.run(mcp.call_tool("get_character", {"name": name, "position": position}))
    return result.structured_content


def error_message(name: str, position: str) -> str:
    with pytest.raises(ToolError) as error:
        call_get_character(name, position)
    return str(error.value)


def test_one_match_returns_the_character():
    character = call_get_character("Sevro", "rr:c16")
    assert character["name"] == "Sevro"
    assert character["reader_position"] == "rr:c16"


def test_several_matches_return_only_names():
    answer = call_get_character("Augustus", "rr:c44")
    assert set(answer) == {"reader_position", "message", "names"}
    assert len(answer["names"]) == 3


def test_hidden_character_and_invented_name_get_the_same_answer():
    assert error_message("Sevro", "rr:c10") == error_message("Bidon", "rr:c10")


def test_book_alone_places_the_reader_at_its_start():
    assert call_get_character("Darrow", "gs")["reader_position"] == "gs:p"


def test_position_is_required():
    tools = asyncio.run(mcp.list_tools())
    assert tools[0].input_schema["required"] == ["name", "position"]


def test_unknown_position_explains_the_format():
    message = error_message("Darrow", "chapitre 10")
    assert "« chapitre 10 » n'existe pas" in message
    assert "rr:c10" in message


def test_position_description_lists_every_book():
    tools = asyncio.run(mcp.list_tools())
    description = tools[0].input_schema["properties"]["position"]["description"]
    for book in data.series.books:
        assert f"{book.id} (" in description


def test_related_character_id_is_never_sent():
    assert call_get_character("Darrow", "rr:c5")["relations"] == [
        {"type": "spouse", "name": "Eo of Lykos", "disproved": False}
    ]


def test_group_is_described_in_words_without_its_id():
    assert call_get_character("Sevro", "rr:c30")["groups"] == [
        {"name": "Mars", "label": "Maison", "context": "À l'Institut"}
    ]
