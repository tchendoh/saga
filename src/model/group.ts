import { isVisible, type Position } from "./position.ts";
import type { Character, Edition, Group, GroupKind, Language, MembershipWay, Series } from "./schema.ts";
import { inEdition, resolveTerms } from "./text.ts";
import { viewCharacter } from "./view.ts";

export type GroupMember = { id: string; name: string; how?: MembershipWay };

/** What the reader is allowed to see of a group (a family, a faction…) and of its members. */
export type GroupView = {
  id: string;
  name: string;
  kind: GroupKind;
  hex?: string;
  words?: string;
  seat?: string;
  region?: string;
  facts: string[];
  /** Born, sorted, appointed or otherwise belonging to the group. */
  members: GroupMember[];
  /** Entered the group by marriage. */
  byMarriage: GroupMember[];
  /** Sworn to the group without belonging to it. */
  sworn: GroupMember[];
  /** Whose link with the group has ended. */
  former: GroupMember[];
};

/**
 * Returns null when the group is not known yet at this position.
 * `sheet` is the group's own sheet (groups/<id>.yaml), when it has one.
 */
export function viewGroup(
  series: Series,
  groupId: string,
  sheet: Group | undefined,
  characters: Character[],
  position: Position,
  edition: Edition,
  language: Language,
): GroupView | null {
  const ref = series.groups.find((g) => g.id === groupId);
  if (!ref) return null;
  if (sheet?.introduced && !isVisible(series, sheet.introduced, position, sheet.introduced)) return null;

  const visible = <E extends { since: string }>(entries: E[]) => entries.filter((e) => isVisible(series, e.since, position, sheet?.introduced));
  // Un lien à date de fin inconnue reste masqué ; un lien terminé n'est plus actuel.
  const ended = (e: { until?: string }) => e.until !== undefined && e.until !== "unknown" && isVisible(series, e.until, position);
  const known = <E extends { since: string; until?: string }>(entries: E[]) => visible(entries).filter((e) => e.until !== "unknown");

  const buckets = { members: [] as GroupMember[], byMarriage: [] as GroupMember[], sworn: [] as GroupMember[], former: [] as GroupMember[] };
  for (const character of characters) {
    const links = known(character.memberships.filter((m) => m.group === groupId));
    if (links.length === 0) continue;
    const view = viewCharacter(series, character, position, edition, language, characters);
    if (!view) continue;
    const current = links.filter((m) => !ended(m));
    // Un seul classement par personnage : membre, puis par mariage, puis fidèle, sinon ancien.
    const pick = current.find((m) => m.how !== "marriage" && m.how !== "sworn") ?? current.find((m) => m.how === "marriage") ?? current[0];
    const member = { id: character.id, name: view.name, ...(pick?.how ? { how: pick.how } : {}) };
    if (!pick) buckets.former.push(member);
    else if (pick.how === "marriage") buckets.byMarriage.push(member);
    else if (pick.how === "sworn") buckets.sworn.push(member);
    else buckets.members.push(member);
  }
  const byName = (a: GroupMember, b: GroupMember) => a.name.localeCompare(b.name, language);
  for (const list of Object.values(buckets)) list.sort(byName);

  const words = visible(sheet?.words ?? []).at(-1);
  const seat = known(sheet?.seats ?? []).filter((s) => !ended(s)).at(-1);
  const facts = visible(sheet?.facts ?? []).map((f) => resolveTerms(f.value[language] ?? f.value.fr ?? f.value.en ?? "", series, edition));

  return {
    id: ref.id,
    name: inEdition(ref.name, edition),
    kind: ref.kind,
    ...(ref.hex ? { hex: ref.hex } : {}),
    ...(words ? { words: inEdition(words.value, edition) } : {}),
    ...(seat ? { seat: inEdition(seat.value, edition) } : {}),
    ...(sheet?.region ? { region: inEdition(sheet.region, edition) } : {}),
    facts,
    ...buckets,
  };
}
