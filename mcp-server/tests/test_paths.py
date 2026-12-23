"""Le serveur trouve les données du dépôt."""

from app.paths import DATA_DIR


def test_red_rising_series_file_is_found():
    assert (DATA_DIR / "red-rising" / "series.yaml").is_file()
