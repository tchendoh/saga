import { isVisible, labelIndex, type Position } from "./position.ts";
import type { Character, Edition, EditionText, Gender, GroupKind, Language, MembershipWay, RelationType, Role, Series } from "./schema.ts";
import { inEdition, resolveTerms } from "./text.ts";

/**
 * The line of the card where a membership is shown. It follows the group's kind, except that
 * a sworn membership is an allegiance whatever the group (Bronn sworn to the Lannisters).
 */
export type GroupRole = "family" | "people" | "schoolHouse" | "side" | "allegiance" | "office" | "caste";
export const GROUP_ROLES: GroupRole[] = ["family", "people", "schoolHouse", "side", "allegiance", "office", "caste"];

export function roleOf(kind: GroupKind, how?: MembershipWay): GroupRole {
  if (how === "sworn") return "allegiance";
  const byKind: Record<GroupKind, GroupRole> = { family: "family", "school-house": "schoolHouse", side: "side", faction: "allegiance", institution: "office", caste: "caste", people: "people" };
  return byKind[kind];
}

/** What the reader is allowed to see of a character, resolved for one edition and language. */
export type CharacterView = {
  id: string;
  /**
   * How the character is referred to: the latest revealed name or, while no name is revealed,
   * the first revealed alias ("Mustang"). Used in lists, links and sorting.
   */
  name: string;
  /** False while the reader knows only an alias: the card then says the name is unknown. */
  nameKnown: boolean;
  /** Names the character had before the current one, most recent first. */
  previousNames: string[];
  aliases: string[];
  /** Absent when the series has no colors. */
  color?: { id: string; name: string; hex: string; particle?: string };
  roles: Role[];
  /** Current group for each line of the card (family, allegiance…). */
  groups: Partial<Record<GroupRole, { id: string; name: string }>>;
  /** Color of the family, used to tint the card when the series has no colors. */
  familyHex?: string;
  /** Groups and titles that have ended, oldest first. `sworn` marks a former allegiance to a family. */
  formerGroups: { name: string; sworn?: boolean }[];
  title?: string;
  relations: { type: RelationType; targetId: string; targetName: string; targetGender?: Gender }[];
  /** Index of the book where the character first appears. */
  introducedIndex: number;
  facts: string[];
  death?: string;
  /** Photo, with the object-position that centers the face in a square frame. */
  portrait?: { src: string; position: string; ratio: number; x: number; y: number };
  /** Every visible name and alias, in every edition, normalized for search. */
  searchKeys: string[];
  /** Other visible characters who share a first name with this one (filled by withHomonyms). */
  homonyms?: { id: string; name: string }[];
};

/**
 * How a character is referred to at a position: the latest visible name, else the first visible
 * alias. Validation guarantees that one of them is visible once the character is introduced.
 */
function referenceName(series: Series, character: Character, position: Position, edition: Edition): string {
  const shown = <E extends { since: string }>(entries: E[]) => entries.filter((e) => isVisible(series, e.since, position, character.introduced));
  const entry = shown(character.names).at(-1) ?? shown(character.aliases)[0];
  return inEdition(entry.value, edition);
}

/** Words that open a name without identifying anyone ("The Ash Lord"). */
const NAME_PREFIXES = new Set(["the", "lord", "lady", "ser", "sir", "old", "little"]);

/**
 * Marks characters who share a first name among those visible ("Pax" and "Pax au Telemanus"),
 * so the card can say who not to confuse them with. Only visible names count: no spoiler.
 */
export function withHomonyms(views: CharacterView[]): CharacterView[] {
  const firstWord = (name: string) => name.trim().split(/\s+/)[0].toLowerCase();
  const words = (view: CharacterView) =>
    new Set([view.name, ...view.previousNames, ...view.aliases].map(firstWord).filter((w) => w.length > 1 && !NAME_PREFIXES.has(w)));
  const byWord = new Map<string, CharacterView[]>();
  for (const view of views) for (const word of words(view)) byWord.set(word, [...(byWord.get(word) ?? []), view]);
  return views.map((view) => {
    const others = new Map<string, string>();
    for (const word of words(view)) for (const other of byWord.get(word)!) if (other.id !== view.id) others.set(other.id, other.name);
    return others.size === 0 ? view : { ...view, homonyms: [...others].map(([id, name]) => ({ id, name })) };
  });
}


/**
 * Rewritten facts accumulate; draft facts are snapshots of the character at each book,
 * so only the latest visible draft is shown.
 */
function visibleFacts<T extends { draft?: boolean }>(facts: T[]): T[] {
  const latestDraft = facts.filter((f) => f.draft).at(-1);
  return facts.filter((f) => !f.draft || f === latestDraft);
}

/** Lowercase, without accents, for tolerant comparisons ("Éo" matches "eo"). */
export function normalize(text: string): string {
  return text.normalize("NFD").replace(/\p{Diacritic}/gu, "").toLowerCase().trim();
}

function allEditions(text: EditionText): string[] {
  return typeof text === "string" ? [text] : Object.values(text);
}

/**
 * Exception à visibleFrom : un rôle (narrateur) est annoncé par le titre du chapitre,
 * il est donc visible dès la section indiquée au lieu de la suivante.
 */
function isRoleVisible(series: Series, since: string, position: Position): boolean {
  return labelIndex(series, since) <= position;
}

/** Returns null when the character has not been introduced yet at this position. */
export function viewCharacter(
  series: Series,
  character: Character,
  position: Position,
  edition: Edition,
  language: Language,
  all: Character[] = [],
): CharacterView | null {
  if (!isVisible(series, character.introduced, position, character.introduced)) return null;
  // Generic over the whole entry, so extra fields (like a fact's `draft`) keep their type.
  const visible = <E extends { since: string }>(entries: E[]) => entries.filter((entry) => isVisible(series, entry.since, position, character.introduced));

  const names = visible(character.names);
  const aliases = visible(character.aliases);
  const colorId = visible(character.colors).at(-1)?.value;
  const color = series.colors.find((c) => c.id === colorId);
  const death = character.death && isVisible(series, character.death.since, position) ? resolveTerms(character.death.value[language], series, edition) : undefined;

  // Un lien à date de fin inconnue reste masqué ; un lien terminé n'est plus actuel.
  // Générique sur l'entrée entière, pour garder ses autres champs (group, how).
  type Ranged = { since: string; until?: string };
  const known = <E extends Ranged>(entries: E[]) => visible(entries).filter((e) => e.until !== "unknown");
  const ended = (e: Ranged) => e.until !== undefined && isVisible(series, e.until, position);
  const current = <T>(entries: (Ranged & { value: T })[]) => known(entries).filter((e) => !ended(e)).at(-1)?.value;
  // Appartenances : la plus récente de chaque ligne (famille, allégeance…), parmi celles qui ne sont pas terminées.
  const memberships = known(character.memberships);
  const groupOf = (id: string) => series.groups.find((g) => g.id === id);
  const groups: Partial<Record<GroupRole, { id: string; name: string }>> = {};
  let familyHex: string | undefined;
  for (const m of memberships.filter((m) => !ended(m))) {
    const group = groupOf(m.group);
    if (!group) continue;
    const role = roleOf(group.kind, m.how);
    groups[role] = { id: group.id, name: inEdition(group.name, edition) };
    if (role === "family") familyHex = group.hex;
  }
  // Anciennes appartenances et anciens titres, dans une seule liste « Anciennement ».
  const formerGroups = [
    ...memberships.filter(ended).flatMap((m) => {
      const group = groupOf(m.group);
      // Une ancienne allégeance envers une famille est précisée : « Baratheon (allégeance) » pour Stannis.
      return group ? [{ name: inEdition(group.name, edition), ...(m.how === "sworn" && group.kind === "family" ? { sworn: true } : {}) }] : [];
    }),
    ...known(character.titles)
      .filter(ended)
      .map((e) => ({ name: inEdition(e.value, edition) })),
  ];
  const title = current(character.titles);

  const relations = visible(character.relations).flatMap(({ value }) => {
    const target = all.find((c) => c.id === value.target);
    if (!target || !isVisible(series, target.introduced, position, target.introduced)) return [];
    return [{ type: value.type, targetId: target.id, targetName: referenceName(series, target, position, edition), targetGender: target.gender }];
  });

  return {
    id: character.id,
    groups,
    familyHex,
    formerGroups,
    title: title && inEdition(title, edition),
    relations,
    introducedIndex: labelIndex(series, character.introduced),
    // The latest revealed name is the one the reader knows best.
    name: referenceName(series, character, position, edition),
    nameKnown: names.length > 0,
    // Un ancien nom qui ouvre le nom actuel (« Virginia », puis « Virginia au Augustus ») n'a pas changé : on a appris la suite.
    previousNames: names
      .slice(0, -1)
      .reverse()
      .map((n) => inEdition(n.value, edition))
      .filter((previous) => !inEdition(names.at(-1)!.value, edition).startsWith(`${previous} `)),
    aliases: aliases.map((alias) => inEdition(alias.value, edition)),
    color: color && { id: color.id, name: inEdition(color.name, edition), hex: color.hex, particle: color.particle && inEdition(color.particle, edition) },
    roles: [...new Set(character.roles.filter((r) => isRoleVisible(series, r.since, position)).map((r) => r.value))],
    facts: visibleFacts(visible(character.facts)).map((fact) => resolveTerms(fact.value[language] ?? fact.value.fr ?? fact.value.en ?? "", series, edition)),
    death,
    ...(character.portrait ? { portrait: { src: `/portraits/${series.id}/${character.portrait.file}`, position: facePosition(character.portrait), ratio: character.portrait.ratio, x: character.portrait.x, y: character.portrait.y } } : {}),
    // Les titres visibles aussi, actuels ou anciens : on cherche « Storm Knight » comme on cherchait le surnom.
    searchKeys: [...names, ...aliases, ...known(character.titles)].flatMap((entry) => allEditions(entry.value)).map(normalize),
  };
}

/**
 * CSS object-position that puts the face at the center of a frame (object-fit: cover); the frame is
 * square by default, or `frameRatio` wide / high (a phone held sideways).
 * With cover, a position p aligns the image's p point with the frame's p point; we look for the p
 * that brings the face (fx) to the middle, then clamp it so the image still fills the frame.
 */
export function facePosition({ x, y, ratio }: { x: number; y: number; ratio: number }, frameRatio = 1): string {
  const along = (face: number, overflow: number) => (overflow <= 1 ? 0.5 : Math.min(1, Math.max(0, (face * overflow - 0.5) / (overflow - 1))));
  const px = along(x, ratio / frameRatio);
  const py = along(y, frameRatio / ratio);
  return `${Math.round(px * 100)}% ${Math.round(py * 100)}%`;
}

/** Keeps the characters whose visible names, aliases or titles contain the query, in any edition. */
export function search(views: CharacterView[], query: string): CharacterView[] {
  const q = normalize(query);
  if (q === "") return views;
  return views.filter((view) => view.searchKeys.some((key) => key.includes(q)));
}

/** Protagonist first, then narrators, then everyone else by name. */
export function compareViews(locale: string) {
  const rank = (view: CharacterView) => (view.roles.includes("protagonist") ? 0 : view.roles.includes("narrator") ? 1 : 2);
  return (a: CharacterView, b: CharacterView) => rank(a) - rank(b) || a.name.localeCompare(b.name, locale);
}

/** Splits a name so the color particle ("au", "of"…) can be styled on its own. */
export function nameParts(name: string, particle?: string): { text: string; isParticle: boolean }[] {
  if (!particle) return [{ text: name, isParticle: false }];
  return name.split(/(\s+)/).map((text) => ({ text, isParticle: text.toLowerCase() === particle.toLowerCase() }));
}

/**
 * True when something about the character became visible after the reader marked them as known,
 * i.e. revealed in a book after `knownAt` and up to the current position.
 */
export function hasNewInfo(series: Series, character: Character, knownAt: Position, position: Position): boolean {
  const entries: { since: string }[] = [
    ...character.names,
    ...character.aliases,
    ...character.colors,
    ...character.memberships,
    ...character.titles,
    ...character.relations,
    ...character.facts,
    ...(character.death ? [character.death] : []),
    // La fin d'un lien est aussi une nouvelle information.
    ...[...character.memberships, ...character.titles].flatMap((e) => (e.until && e.until !== "unknown" ? [{ since: e.until }] : [])),
  ];
  const newRole = character.roles.some((r) => isRoleVisible(series, r.since, position) && !isRoleVisible(series, r.since, knownAt));
  return (
    newRole ||
    entries.some((entry) => {
      // Une mort n'apparait jamais avec le personnage : pas d'exception pour elle.
      const introduced = entry === character.death ? undefined : character.introduced;
      return isVisible(series, entry.since, position, introduced) && !isVisible(series, entry.since, knownAt, introduced);
    })
  );
}

export type GroupBy = "name" | "family" | "side" | "allegiance";

/** Splits views into titled groups; characters without a value go last, under `otherLabel`. */
export function groupViews(views: CharacterView[], by: GroupBy, otherLabel: string): { title?: string; views: CharacterView[] }[] {
  if (by === "name") return [{ views }];
  const groups = new Map<string, CharacterView[]>();
  for (const view of views) {
    const key = view.groups[by]?.name ?? "";
    groups.set(key, [...(groups.get(key) ?? []), view]);
  }
  return [...groups.entries()]
    .sort(([a], [b]) => (a === "" ? 1 : b === "" ? -1 : a.localeCompare(b)))
    .map(([key, list]) => ({ title: key || otherLabel, views: list }));
}
