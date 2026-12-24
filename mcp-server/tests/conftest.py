"""Données partagées entre les tests."""

import pytest

from app.loading import SeriesData, load_red_rising


@pytest.fixture(scope="session")
def red_rising() -> SeriesData:
    """Les vraies fiches de Red Rising, lues une seule fois."""
    return load_red_rising()
