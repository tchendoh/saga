import { bookOf, labelIndex, visibleFrom } from "./position.ts";
import type { Character, Group, Language, Series } from "./schema.ts";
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
      problems.push(`${where}: ${field} refers to unknown position "${bookId}"`);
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
    memberships: character.memberships,
    titles: character.titles,
    relations: character.relations,
    facts: character.facts,
  };
  for (const [field, entries] of Object.entries(datedFields)) {
    entries.forEach((entry, i) => {
      const since = index(entry.since, `${field}[${i}].since`);
      // Le tome seul (« gs ») reste permis pour un personnage introduit à un chapitre de ce tome (« gs:c12 ») :
      // la fiche entière est cachée jusqu'à son apparition.
      if (since !== undefined && since < introduced && entry.since !== bookOf(character.introduced)) {
        problems.push(`${where}: ${field}[${i}] is revealed before the character is introduced`);
      }
    });
  }

  const shown = (since: string) => {
    try {
      return visibleFrom(series, since, character.introduced) <= introduced;
    } catch {
      return false; // position inconnue, déjà signalée plus haut
    }
  };
  // Un nom, ou à défaut un surnom : la fiche dit alors que le nom est inconnu.
  if (![...character.names, ...character.aliases].some((entry) => shown(entry.since))) {
    problems.push(`${where}: needs at least one names or aliases entry visible from "${character.introduced}"`);
  }
  // Les couleurs ne sont exigées que si la série en déclare.
  if (series.colors.length > 0 && !character.colors.some((entry) => shown(entry.since))) {
    problems.push(`${where}: needs at least one colors entry visible from "${character.introduced}"`);
  }

  const colorIds = new Set(series.colors.map((color) => color.id));
  character.colors.forEach((entry, i) => {
    if (!colorIds.has(entry.value)) problems.push(`${where}: colors[${i}] "${entry.value}" is not a known color`);
  });

  const groupIds = new Set(series.groups.map((group) => group.id));
  character.memberships.forEach((entry, i) => {
    if (!groupIds.has(entry.group)) problems.push(`${where}: memberships[${i}] "${entry.group}" is not a group of the series`);
  });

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
    // Le tome seul de son apparition reste permis : l'app n'affiche le lien qu'une fois l'autre personnage visible.
    if (since !== undefined && targetIntroduced !== undefined && since < targetIntroduced && entry.since !== bookOf(target.introduced)) {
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
  for (const field of ["memberships", "titles", "relations"] as const) {
    character[field].forEach((entry, i) => {
      if (!entry.until || entry.until === "unknown") return;
      const start = index(entry.since, `${field}[${i}].since`);
      const end = index(entry.until, `${field}[${i}].until`);
      if (start === undefined || end === undefined) return;
      if (series.medium === "books" ? end <= start : end < start) problems.push(`${where}: ${field}[${i}] ends before it starts`);
    });
  }
  // Une relation démentie l'est après avoir été crue.
  character.relations.forEach((entry, i) => {
    if (!entry.disproved) return;
    const start = index(entry.since, `relations[${i}].since`);
    const end = index(entry.disproved, `relations[${i}].disproved`);
    if (start === undefined || end === undefined) return;
    if (series.medium === "books" ? end <= start : end < start) problems.push(`${where}: relations[${i}] is disproved before it starts`);
  });

  if (character.death) {
    const since = index(character.death.since, "death.since");
    // Livres : une mort n'est jamais montrée en même temps que le personnage. Un tome seul est visible dès son début,
    // donc une mort datée du tome d'introduction (« rr ») serait montrée trop tôt : on la note au tome suivant,
    // ou au chapitre où elle arrive (« rr:c40 »), qui n'est montré qu'à partir du chapitre suivant.
    // Télé : on note l'épisode où ça arrive, qui peut être celui de l'introduction.
    const tooEarly =
      since !== undefined &&
      (series.medium === "books" ? visibleFrom(series, character.death.since) <= introduced : since < introduced);
    if (tooEarly) {
      problems.push(`${where}: death must be revealed after the ${series.medium === "books" ? "book" : "episode"} where the character is introduced`);
    }
  }

  return problems;
}

/** Same spoiler-safety rules for a group sheet: known units, nothing before `introduced`, known overlords. */
export function checkGroup(series: Series, group: Group): string[] {
  const problems: string[] = [];
  const where = `group "${group.id}"`;
  const index = (label: string, field: string): number | undefined => {
    try {
      return labelIndex(series, label);
    } catch {
      problems.push(`${where}: ${field} refers to unknown position "${label}"`);
      return undefined;
    }
  };
  const introduced = group.introduced === undefined ? 0 : index(group.introduced, "introduced");
  if (introduced === undefined) return problems;

  const datedFields = { words: group.words, sigil: group.sigil, seats: group.seats, overlords: group.overlords, facts: group.facts };
  for (const [field, entries] of Object.entries(datedFields)) {
    entries.forEach((entry, i) => {
      const since = index(entry.since, `${field}[${i}].since`);
      if (since !== undefined && since < introduced) problems.push(`${where}: ${field}[${i}] is revealed before the group is introduced`);
    });
  }
  for (const field of ["seats", "overlords"] as const) {
    group[field].forEach((entry, i) => {
      if (!entry.until || entry.until === "unknown") return;
      const start = index(entry.since, `${field}[${i}].since`);
      const end = index(entry.until, `${field}[${i}].until`);
      if (start !== undefined && end !== undefined && (series.medium === "books" ? end <= start : end < start)) problems.push(`${where}: ${field}[${i}] ends before it starts`);
    });
  }
  const ids = new Set(series.groups.map((g) => g.id));
  group.overlords.forEach((entry, i) => {
    if (!ids.has(entry.value)) problems.push(`${where}: overlords[${i}] "${entry.value}" is not a known group`);
  });
  return problems;
}
