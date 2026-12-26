"""Emplacement des fichiers utilisés par le serveur."""

from pathlib import Path

# paths.py -> app/ -> mcp-server/ -> racine du dépôt
REPO_ROOT = Path(__file__).resolve().parents[2]

# Les fiches en YAML, communes à tous les projets.
DATA_DIR = REPO_ROOT / "data"

# Les fichiers de l'app iOS. « v1 » est le numéro du format : il change si une ancienne app ne sait plus les lire.
EXPORT_DIR = REPO_ROOT / "mcp-server" / "export" / "v1"

# Les fichiers livrés avec l'app, copiés dans le projet Xcode.
APP_DATA_DIR = REPO_ROOT / "ios" / "saga" / "saga" / "Data"
