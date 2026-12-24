"""Serveur MCP de Saga : compagne de séries/livres sans divulgâcheur."""

from typing import Any

from mcp.server import MCPServer
from mcp.server.mcpserver.exceptions import ToolError
from mcp.types import ToolAnnotations

mcp = MCPServer("saga")


# your tools go here

if __name__ == "__main__":
    mcp.run()