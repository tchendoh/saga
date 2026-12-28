"""Produit les fichiers de l'app iOS. À lancer après une modification des fiches : uv run python export_app.py

Un fichier par combinaison : red-rising.fr-en.json = descriptions en français, édition anglaise des livres.
Pour une série télé, l'édition est la version regardée : originale (en) ou doublée (fr).
"""

import json
import shutil
from typing import get_args

from app.loading import SeriesData, load_game_of_thrones, load_red_rising
from app.paths import APP_DATA_DIR, EXPORT_DIR
from app.series import Edition, Language
from app.versions import app_content, with_release

# L'app commence en français, avec les noms de l'édition anglaise. Elle ne sait pas encore lire une série télé.
BUNDLED = ["red-rising.fr-en.json"]


def main() -> None:
    EXPORT_DIR.mkdir(parents=True, exist_ok=True)
    for data in (load_red_rising(), load_game_of_thrones()):
        for language in get_args(Language):
            for edition in get_args(Edition):
                export(data, language, edition)

    APP_DATA_DIR.mkdir(parents=True, exist_ok=True)
    for name in BUNDLED:
        shutil.copyfile(EXPORT_DIR / name, APP_DATA_DIR / name)
        print(f"{name} : copié dans le projet Xcode")


def export(data: SeriesData, language: Language, edition: Edition) -> None:
    path = EXPORT_DIR / f"{data.series.id}.{language}-{edition}.json"
    published = json.loads(path.read_text(encoding="utf-8")) if path.exists() else None
    result = with_release(app_content(data, language, edition), published)
    if result == published:
        print(f"{path.name} : rien n'a changé (publication {result['release']})")
        return
    path.write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    versions = sum(len(character["versions"]) for character in result["characters"])
    print(f"{path.name} : publication {result['release']}, {len(result['characters'])} fiches, {versions} versions")


if __name__ == "__main__":
    main()
