import { labelIndex } from "./position.ts";
import type { Character, House, Language, Series } from "./schema.ts";
import { termIds } from "./text.ts";

/**
 * Spoiler-safety rules that Zod alone cannot express, because they need the series.
 * Returns a list of human-readable problems (empty when everything is fine).
 */
export function checkCharacter(series: Series, character: Character, all: Character[] = [character]): string[] {
  const problems: string[] = [];
  const where = `character "${character.id}"`;
  const index = (bookId: string, field: string): number | undefined => {
    try {
      return labelIndex(series, bookId);
    } catch {
      problems.push(`${where}: ${field} refers to unknown book "${bookId}"`);
      return undefined;
    }
  };

  const introduced = index(character.introduced, "introduced");
  if (introduced === undefined) return problems;

  const datedFields = {
    names: character.names,
    aliases: character.aliases,
    colors: character.colors,
    roles: character.roles,
    houses: character.houses,
    allegiances: character.allegiances,
    titles: character.titles,
    relations: character.relations,
    facts: character.facts,
  };
  for (const [field, entries] of Object.entries(datedFields)) {
    entries.forEach((entry, i) => {
      const since = index(entry.since, `${field}[${i}].since`);
      if (since !== undefined && since < introduced) {
        problems.push(`${where}: ${field}[${i}] is revealed before the character is introduced`);
      }
    });
  }

  // Les couleurs ne sont exigées que si la série en déclare.
  const required = series.colors.length > 0 ? (["names", "colors"] as const) : (["names"] as const);
  for (const field of required) {
    if (!character[field].some((entry) => entry.since === character.introduced)) {
      problems.push(`${where}: needs at least one ${field} entry visible from "${character.introduced}"`);
    }
  }

  const colorIds = new Set(series.colors.map((color) => color.id));
  character.colors.forEach((entry, i) => {
    if (!colorIds.has(entry.value)) problems.push(`${where}: colors[${i}] "${entry.value}" is not a known color`);
  });

  for (const [field, list] of [
    ["houses", series.houses],
    ["allegiances", series.allegiances],
  ] as const) {
    const ids = new Set(list.map((item) => item.id));
    character[field].forEach((entry, i) => {
      if (!ids.has(entry.value)) problems.push(`${where}: ${field}[${i}] "${entry.value}" is not defined in the series`);
    });
  }

  const byId = new Map(all.map((c) => [c.id, c]));
  character.relations.forEach((entry, i) => {
    const target = byId.get(entry.value.target);
    if (!target) {
      problems.push(`${where}: relations[${i}] targets unknown character "${entry.value.target}"`);
      return;
    }
    // A relation must not reveal a character the reader has not met yet.
    const since = index(entry.since, `relations[${i}].since`);
    const targetIntroduced = index(target.introduced, `relations[${i}] target introduced`);
    if (since !== undefined && targetIntroduced !== undefined && since < targetIntroduced) {
      problems.push(`${where}: relations[${i}] is revealed before "${target.id}" is introduced`);
    }
  });

  // Every {term:id} marker in a description must point to a term defined in the series.
  const termSet = new Set(series.terms.map((term) => term.id));
  const texts: { field: string; value: Partial<Record<Language, string>> }[] = [
    ...character.facts.map((fact, i) => ({ field: `facts[${i}]`, value: fact.value })),
    ...(character.death ? [{ field: "death", value: character.death.value }] : []),
  ];
  for (const { field, value } of texts) {
    for (const [language, text] of Object.entries(value)) {
      for (const id of termIds(text ?? "")) {
        if (!termSet.has(id)) problems.push(`${where}: ${field}.${language} uses unknown term "${id}"`);
      }
    }
  }

  // Un lien qui prend fin : la fin vient après le début (au plus tôt dans la même unité, pour la télé).
  for (const field of ["houses", "allegiances", "titles"] as const) {
    character[field].forEach((entry, i) => {
      if (!entry.until || entry.until === "unknown") return;
      const start = index(entry.since, `${field}[${i}].since`);
      const end = index(entry.until, `${field}[${i}].until`);
      if (start === undefined || end === undefined) return;
      if (series.medium === "books" ? end <= start : end < start) problems.push(`${where}: ${field}[${i}] ends before it starts`);
    });
  }

  if (character.death) {
    const since = index(character.death.since, "death.since");
    // Livres : ce qui arrive dans un tome n'est montré qu'à partir du tome suivant.
    // Télé : on note l'épisode où ça arrive, qui peut être celui de l'introduction.
    const tooEarly = series.medium === "books" ? since !== undefined && since <= introduced : since !== undefined && since < introduced;
    if (tooEarly) {
      problems.push(`${where}: death must be revealed after the ${series.medium === "books" ? "book" : "episode"} where the character is introduced`);
    }
  }

  return problems;
}

/** Same spoiler-safety rules for a house sheet: known units, nothing before `introduced`, known overlords. */
export function checkHouse(series: Series, house: House): string[] {
  const problems: string[] = [];
  const where = `house "${house.id}"`;
  const index = (label: string, field: string): number | undefined => {
    try {
      return labelIndex(series, label);
    } catch {
      problems.push(`${where}: ${field} refers to unknown book "${label}"`);
      return undefined;
    }
  };
  const introduced = house.introduced === undefined ? 0 : index(house.introduced, "introduced");
  if (introduced === undefined) return problems;

  const datedFields = { words: house.words, sigil: house.sigil, seats: house.seats, overlords: house.overlords, facts: house.facts };
  for (const [field, entries] of Object.entries(datedFields)) {
    entries.forEach((entry, i) => {
      const since = index(entry.since, `${field}[${i}].since`);
      if (since !== undefined && since < introduced) problems.push(`${where}: ${field}[${i}] is revealed before the house is introduced`);
    });
  }
  for (const field of ["seats", "overlords"] as const) {
    house[field].forEach((entry, i) => {
      if (!entry.until || entry.until === "unknown") return;
      const start = index(entry.since, `${field}[${i}].since`);
      const end = index(entry.until, `${field}[${i}].until`);
      if (start !== undefined && end !== undefined && (series.medium === "books" ? end <= start : end < start)) problems.push(`${where}: ${field}[${i}] ends before it starts`);
    });
  }
  const ids = new Set(series.houses.map((h) => h.id));
  house.overlords.forEach((entry, i) => {
    if (!ids.has(entry.value)) problems.push(`${where}: overlords[${i}] "${entry.value}" is not a known house`);
  });
  return problems;
}
