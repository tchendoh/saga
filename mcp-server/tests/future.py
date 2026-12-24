"""Outil de test : les données sans la suite de l'histoire."""


def remove_future(data, reader_index):
    """Les données telles qu'elles seraient si la suite de l'histoire n'était pas écrite."""
    rank = {position: index for index, position in enumerate(data.positions)}

    def is_future(label):
        return rank[label] > reader_index

    known = {id for id, character in data.characters.items() if not is_future(character.introduced)}
    characters = {}
    for id in known:
        character = data.characters[id]
        update = {}
        for field in ("names", "aliases", "colors", "roles", "memberships", "titles", "relations", "facts"):
            entries = [entry for entry in getattr(character, field) if not is_future(entry.since)]
            if field == "relations":
                entries = [entry for entry in entries if entry.value.target in known]
            for date in ("until", "disproved"):
                entries = [
                    entry.model_copy(update={date: None})
                    if getattr(entry, date, None) not in (None, "unknown") and is_future(getattr(entry, date))
                    else entry
                    for entry in entries
                ]
            update[field] = entries
        if character.death and is_future(character.death.since):
            update["death"] = None
        characters[id] = character.model_copy(update=update)
    return data.model_copy(update={"characters": characters})
