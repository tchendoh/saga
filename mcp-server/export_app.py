"""Produit le fichier de l'app iOS. À lancer après une modification des fiches : uv run python export_app.py"""

import json

from app.loading import load_red_rising
from app.paths import EXPORT_DIR
from app.versions import app_content, with_release


def main() -> None:
    content = app_content(load_red_rising())
    path = EXPORT_DIR / f"{content['series']}.json"
    published = json.loads(path.read_text(encoding="utf-8")) if path.exists() else None
    result = with_release(content, published)
    if result == published:
        print(f"{path.name} : rien n'a changé (publication {result['release']})")
        return
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(result, ensure_ascii=False, indent=1) + "\n", encoding="utf-8")
    versions = sum(len(character["versions"]) for character in result["characters"])
    print(f"{path.name} : publication {result['release']}, {len(result['characters'])} fiches, {versions} versions")


if __name__ == "__main__":
    main()
