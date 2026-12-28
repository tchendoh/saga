"""Les résumés de chapitres et leur éditeur local."""

import json

import pytest
from starlette.testclient import TestClient

from app.chapters import Chapter, ChapterTitle, Summary, read_chapters, write_book
from app.paths import DATA_DIR
from app.summaries import read_summaries, save_summary
from edit_summaries import clean_title, create_app


@pytest.fixture
def client(red_rising, tmp_path):
    reader = tmp_path / "reader.json"
    reader.write_text(json.dumps({"position": "rr:c2"}))
    references = {
        position: {"title": f"Titre {position}", "events": [], "paragraphs": ["Note."], "characters": []}
        for position in ("rr:c1", "rr:c2", "rr:c3")
    }
    return TestClient(create_app(red_rising, references, tmp_path, reader, tmp_path / "drafts.json"), base_url="http://localhost")


def test_real_summaries_are_valid(red_rising):
    read_summaries(DATA_DIR / "red-rising", red_rising.positions)


def test_summaries_are_saved_in_reading_order(tmp_path, red_rising):
    paragraphs = "Premier : « oui ».\n\nDeuxième."
    save_summary(tmp_path, red_rising.positions, "rr:c10", Summary(fr_en=paragraphs))
    save_summary(tmp_path, red_rising.positions, "rr:c2", Summary(fr_en=" Deux ", en_en="Two"))
    saved = read_summaries(tmp_path, red_rising.positions)
    assert list(saved) == ["rr:c2", "rr:c10"]
    assert saved["rr:c2"] == Summary(fr_en="Deux", en_en="Two")
    assert saved["rr:c10"].fr_en == paragraphs


def test_empty_summary_is_removed_without_touching_the_others(tmp_path, red_rising):
    for position in ("rr:c1", "rr:c2"):
        save_summary(tmp_path, red_rising.positions, position, Summary(fr_en="Texte"))
    save_summary(tmp_path, red_rising.positions, "rr:c1", Summary(fr_en="  "))
    assert list(read_summaries(tmp_path, red_rising.positions)) == ["rr:c2"]


def test_saving_a_summary_keeps_the_rest_of_the_chapter(tmp_path, red_rising):
    chapter = Chapter(title=ChapterTitle(en="Helldiver"), narrator="Darrow", characters=["darrow", "eo"])
    write_book(tmp_path, "rr", {"rr:c1": chapter, "rr:c2": chapter})
    save_summary(tmp_path, red_rising.positions, "rr:c1", Summary(fr_en="Texte"))
    save_summary(tmp_path, red_rising.positions, "rr:c1", Summary())
    assert read_chapters(tmp_path, red_rising.positions) == {"rr:c1": chapter, "rr:c2": chapter}


def test_the_real_files_survive_the_editor(tmp_path, red_rising):
    """Réécrire un vrai fichier redonne exactement le même texte, commentaires du haut compris."""
    (tmp_path / "chapters").mkdir()
    for path in (DATA_DIR / "red-rising" / "chapters").glob("*.yaml"):
        copy = tmp_path / "chapters" / path.name
        copy.write_text(path.read_text(encoding="utf-8"), encoding="utf-8")
        write_book(tmp_path, path.stem, read_chapters(tmp_path, red_rising.positions))
        assert copy.read_text(encoding="utf-8") == path.read_text(encoding="utf-8")


def test_a_chapter_written_twice_is_refused(tmp_path, red_rising):
    (tmp_path / "chapters").mkdir()
    (tmp_path / "chapters" / "rr.yaml").write_text("c1:\n  narrator: Darrow\nc1:\n  narrator: Eo\n", encoding="utf-8")
    with pytest.raises(ValueError, match="deux fois"):
        read_chapters(tmp_path, red_rising.positions)


def test_editor_saves_a_summary(client):
    assert client.put("/api/chapters/rr:c1", json={"fr-en": "Bonjour"}).status_code == 200
    assert client.get("/api/chapters/rr:c1").json()["summary"]["fr-en"] == "Bonjour"


def test_editor_never_sends_an_unread_chapter(client):
    assert client.get("/api/chapters/rr:c3").status_code == 403
    assert client.put("/api/chapters/rr:c3", json={"fr-en": "x"}).status_code == 403
    assert "Titre rr:c2" in client.get("/api/chapters").text
    assert "Titre rr:c3" not in client.get("/api/chapters").text


def test_reading_further_unlocks_the_chapter(client):
    assert client.put("/api/reader", json={"position": "rr:c3"}).status_code == 200
    assert client.get("/api/chapters/rr:c3").status_code == 200


def test_another_site_cannot_write(client):
    assert client.put("/api/chapters/rr:c1", content='{"fr-en": "x"}', headers={"content-type": "text/plain"}).status_code == 415
    assert client.get("/api/chapters", headers={"host": "example.com"}).status_code == 400


def test_chapter_number_is_not_repeated_in_the_title():
    assert clean_title("2: the Township") == "The Township"
    assert clean_title("Chapter 7: Darrow: the Calm") == "Darrow: the Calm"
    assert clean_title("Prologue") == "Prologue"


TRANSLATED = {"fr-en": "Un Gold.", "fr-fr": "Un Or.", "en-en": "A Gold."}


def save(client, **changes):
    """Enregistre le résumé traduit, avec des changements, et retourne les versions périmées."""
    response = client.put("/api/chapters/rr:c1", json=TRANSLATED | changes)
    assert response.status_code == 200
    return response.json()["summary"]["outdated"]


def test_changing_the_original_makes_the_translations_outdated(client):
    assert save(client) == []
    assert save(client, **{"fr-en": "Deux Golds."}) == ["fr-fr", "en-en"]
    # Toujours vrai après un nouvel enregistrement, et à la relecture du fichier.
    assert save(client, **{"fr-en": "Deux Golds."}) == ["fr-fr", "en-en"]
    assert client.get("/api/chapters/rr:c1").json()["summary"]["outdated"] == ["fr-fr", "en-en"]


def test_a_translation_is_up_to_date_once_changed_or_confirmed(client):
    save(client)
    save(client, **{"fr-en": "Deux Golds."})
    assert save(client, **{"fr-en": "Deux Golds.", "fr-fr": "Deux Ors."}) == ["en-en"]
    assert save(client, **{"fr-en": "Deux Golds.", "fr-fr": "Deux Ors.", "confirmed": ["en-en"]}) == []


def test_a_missing_translation_is_not_outdated(client):
    save(client, **{"fr-fr": "", "en-en": ""})
    assert save(client, **{"fr-en": "Deux Golds.", "fr-fr": "", "en-en": ""}) == []


def test_saving_one_text_keeps_the_others(client):
    save(client)
    summary = client.put("/api/chapters/rr:c1", json={"fr-en": "Deux Golds."}).json()["summary"]
    assert summary["fr-en"] == "Deux Golds."
    assert (summary["fr-fr"], summary["en-en"]) == ("Un Or.", "A Gold.")


def test_a_draft_stays_out_of_the_data_until_events_are_saved(client, tmp_path):
    drafts = tmp_path / "drafts.json"
    drafts.write_text(json.dumps({"rr:c1": ["Ébauche."], "rr:c2": ["Autre."]}))
    client.put("/api/chapters/rr:c1", json={"fr-en": "Texte"})
    chapter = client.get("/api/chapters/rr:c1").json()
    assert (chapter["draft"], chapter["summary"]["events"]) == (["Ébauche."], [])

    client.put("/api/chapters/rr:c1", json={"events": [" Corrigé. ", ""]})
    chapter = client.get("/api/chapters/rr:c1").json()
    assert (chapter["draft"], chapter["summary"]["events"]) == ([], ["Corrigé."])
    assert json.loads(drafts.read_text()) == {"rr:c2": ["Autre."]}


def test_a_chapter_can_be_marked_done(client):
    save(client, done=True)
    # Modifier le texte ensuite ne change pas le suivi.
    client.put("/api/chapters/rr:c1", json={"fr-en": "Deux Golds."})
    chapter = client.get("/api/chapters").json()["books"][0]["chapters"][1]
    assert (chapter["position"], chapter["done"], chapter["outdated"]) == ("rr:c1", True, True)
