"""Lecture et validation des fiches YAML."""

import pytest
from pydantic import ValidationError

from app.character import Character
from app.loading import find_first_mentions, find_problems, find_uid_problems
from app.series import Book


def test_red_rising_loads_without_problems(red_rising):
    assert "darrow" in red_rising.characters
    assert find_problems(red_rising) == []


def test_introduction_is_deduced_from_the_first_mention():
    positions = ["rr", "rr:c1", "rr:c9", "rr:c10"]
    appearances = {"rr:c10": ["paul"], "rr:c9": ["paul"], "rr:c1": ["eo"]}
    assert find_first_mentions(appearances, positions) == {"eo": "rr:c1", "paul": "rr:c9"}


def test_unknown_position_is_a_problem(red_rising):
    paul = Character(id="paul", introduced="rr:c999", names=[{"value": "Paul", "since": "rr"}])
    data = red_rising.model_copy(update={"characters": {"paul": paul}})
    assert find_problems(data) == ["paul : position inconnue « rr:c999 »"]


def test_misspelled_field_is_refused():
    with pytest.raises(ValidationError):
        Character(id="paul", names=[], alias=[])


def test_opening_section_cannot_use_a_reserved_code():
    with pytest.raises(ValidationError):
        Book(id="da", opening=["p"])


def test_every_sheet_has_its_own_uid(red_rising):
    assert find_uid_problems(red_rising.characters) == []


def test_missing_uid_is_a_problem():
    paul = Character(id="paul", names=[])
    assert "paul : uid manquant" in find_uid_problems({"paul": paul})[0]


def test_shared_uid_is_a_problem():
    paul = Character(id="paul", uid="k7m2xq9d", names=[])
    jean = Character(id="jean", uid="k7m2xq9d", names=[])
    assert find_uid_problems({"paul": paul, "jean": jean}) == ["jean : même uid que « paul »"]


def test_misshapen_uid_is_refused():
    with pytest.raises(ValidationError):
        Character(id="paul", uid="Paul", names=[])
