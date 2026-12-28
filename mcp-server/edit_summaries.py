"""Éditeur local des résumés de chapitres : uv run python edit_summaries.py, puis http://localhost:8765

À gauche, les notes de référence, lues dans sources/ : textes de tiers, jamais commités ni publiés.
À droite, le résumé d'Eric et les deux versions qui en sont tirées, enregistrés dans data/. Les chapitres pas encore lus ne quittent pas ce programme.
"""

import json
import re
import socket
import sys
import webbrowser
from pathlib import Path
from typing import Any

import uvicorn
from starlette.applications import Starlette
from starlette.exceptions import HTTPException
from starlette.middleware import Middleware
from starlette.middleware.trustedhost import TrustedHostMiddleware
from starlette.requests import Request
from starlette.responses import FileResponse, JSONResponse
from starlette.routing import Route

from app.chapters import Summary
from app.loading import SeriesData, load_red_rising
from app.paths import DATA_DIR, REPO_ROOT
from app.positions import book_positions
from app.series import in_edition
from app.summaries import read_summaries, save_summary

PORT = 8765
URL = f"http://localhost:{PORT}"
PAGE = Path(__file__).parent / "editor" / "summaries.html"
REFERENCES = REPO_ROOT / "sources" / "chapter-summaries" / "red-rising" / "chapters.json"
# La position de lecture d'Eric, hors du dépôt.
READER_FILE = REPO_ROOT / "local" / "summary-editor.json"
DEFAULT_READER = "da:c57"
# Les évènements proposés par Claude, hors du dépôt : ils n'entrent dans data/ qu'une fois relus.
DRAFTS_FILE = REPO_ROOT / "local" / "summary-drafts.json"


def read_references(path: Path, data: SeriesData) -> dict[str, dict[str, Any]]:
    """Les notes de référence par position. Les sections suivent le même ordre que nos positions."""
    references = {}
    books = json.loads(path.read_text(encoding="utf-8"))["books"]
    for book, source in zip(data.series.books, books, strict=True):
        for position, chapter in zip(book_positions(book)[1:], source["chapters"], strict=True):
            references[position] = {
                "title": clean_title(chapter["title"]),
                "events": chapter["keyEvents"],
                "paragraphs": chapter["summary"],
                "characters": chapter["characters"],
            }
    return references


def clean_title(title: str) -> str:
    """« 2: the Township » devient « The Township » : la page affiche déjà le numéro."""
    title = re.sub(r"^(Chapter )?\d+\s*:\s*", "", title)
    return title[:1].upper() + title[1:]


def create_app(
    data: SeriesData, references: dict[str, dict], folder: Path, reader_file: Path, drafts_file: Path
) -> Starlette:
    positions = data.positions
    chapters = [position for position in positions if ":" in position]

    def reader() -> str:
        if reader_file.exists():
            saved = json.loads(reader_file.read_text(encoding="utf-8")).get("position")
            if saved in chapters:
                return saved
        return DEFAULT_READER

    def read_drafts() -> dict[str, list[str]]:
        return json.loads(drafts_file.read_text(encoding="utf-8")) if drafts_file.exists() else {}

    def is_read(position: str) -> bool:
        return positions.index(position) <= positions.index(reader())

    def readable(request: Request) -> str:
        """La position demandée, refusée si elle n'existe pas ou si elle n'est pas encore lue."""
        position = request.path_params["position"]
        if position not in chapters:
            raise HTTPException(404, "Ce chapitre n'existe pas.")
        if not is_read(position):
            raise HTTPException(403, "Ce chapitre n'est pas encore lu.")
        return position

    async def json_body(request: Request) -> dict:
        # Un autre site ouvert dans le navigateur ne peut pas envoyer ce type sans permission.
        if request.headers.get("content-type", "").split(";")[0] != "application/json":
            raise HTTPException(415, "JSON attendu.")
        body = await request.json()
        if not isinstance(body, dict):
            raise HTTPException(400, "Objet JSON attendu.")
        return body

    async def page(request: Request) -> FileResponse:
        return FileResponse(PAGE)

    async def list_chapters(request: Request) -> JSONResponse:
        summaries = read_summaries(folder, positions)
        drafts = read_drafts()

        def chapter(position: str) -> dict[str, Any]:
            if not is_read(position):
                return {"position": position, "locked": True}
            summary = summaries.get(position, Summary())
            return {
                "position": position,
                "locked": False,
                "title": references.get(position, {}).get("title", ""),
                "written": bool(summary.fr_en),
                "started": bool(summary.fr_en or summary.events),
                "draft": position in drafts,
                "done": summary.done,
                "complete": all(summary.texts().values()),
                "outdated": bool(summary.outdated),
            }

        books = [
            {
                "id": book.id,
                "title": in_edition(book.title, "en"),
                "chapters": [chapter(position) for position in book_positions(book)[1:]],
            }
            for book in data.series.books
        ]
        return JSONResponse({"reader": reader(), "books": books})

    async def get_chapter(request: Request) -> JSONResponse:
        position = readable(request)
        summary = read_summaries(folder, positions).get(position, Summary())
        # Une ébauche ne sert que tant qu'Eric n'a pas enregistré ses propres évènements.
        draft = [] if summary.events else read_drafts().get(position, [])
        return JSONResponse(
            {"reference": references.get(position), "summary": summary.model_dump(by_alias=True), "draft": draft}
        )

    async def put_chapter(request: Request) -> JSONResponse:
        position = readable(request)
        body = await json_body(request)
        try:
            confirmed = body.pop("confirmed", [])
            # La page n'envoie que ce qui a été modifié : une traduction ajoutée au fichier entretemps est gardée.
            before = read_summaries(folder, positions).get(position, Summary()).model_dump(by_alias=True)
            summary = save_summary(folder, positions, position, Summary.model_validate(before | body), confirmed)
        except ValueError as error:
            raise HTTPException(400, str(error)) from error
        # Les évènements d'Eric remplacent l'ébauche, même s'il a tout effacé.
        drafts = read_drafts()
        if "events" in body and drafts.pop(position, None):
            drafts_file.write_text(json.dumps(drafts, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
        return JSONResponse({"summary": summary.model_dump(by_alias=True)})

    async def put_reader(request: Request) -> JSONResponse:
        position = (await json_body(request)).get("position")
        if position not in chapters:
            raise HTTPException(400, "Position inconnue.")
        reader_file.parent.mkdir(exist_ok=True)
        reader_file.write_text(json.dumps({"position": position}) + "\n", encoding="utf-8")
        return JSONResponse({"saved": True})

    async def on_error(request: Request, error: HTTPException) -> JSONResponse:
        return JSONResponse({"error": error.detail}, status_code=error.status_code)

    return Starlette(
        routes=[
            Route("/", page),
            Route("/api/chapters", list_chapters),
            Route("/api/chapters/{position}", get_chapter),
            Route("/api/chapters/{position}", put_chapter, methods=["PUT"]),
            Route("/api/reader", put_reader, methods=["PUT"]),
        ],
        middleware=[Middleware(TrustedHostMiddleware, allowed_hosts=["localhost", "127.0.0.1"])],
        exception_handlers={HTTPException: on_error},
    )


def main() -> None:
    # « --open » ouvre la page dans le navigateur ; c'est ce que fait la tâche de VS Code.
    open_page = "--open" in sys.argv
    # 127.0.0.1 : accessible de ce Mac seulement.
    try:
        listener = socket.create_server(("127.0.0.1", PORT))
    except OSError:
        print(f"L'éditeur semble déjà ouvert : {URL}")
        if open_page:
            webbrowser.open(URL)
        return

    data = load_red_rising()
    if REFERENCES.exists():
        references = read_references(REFERENCES, data)
    else:
        references = {}
        print("Notes de référence absentes de cette machine : l'éditeur fonctionne sans elles.")
    print(f"Éditeur des résumés : {URL} (Ctrl+C pour arrêter)")
    if open_page:
        webbrowser.open(URL)
    app = create_app(data, references, DATA_DIR / "red-rising", READER_FILE, DRAFTS_FILE)
    uvicorn.Server(uvicorn.Config(app, log_level="warning")).run(sockets=[listener])


if __name__ == "__main__":
    main()
