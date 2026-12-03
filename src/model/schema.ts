import { z } from "zod";

/** Languages available for the interface and for descriptions. */
export const LANGUAGES = ["fr", "en"] as const;
export const Language = z.enum(LANGUAGES);
export type Language = z.infer<typeof Language>;

/** Editions of the books (which translation the reader is reading). */
export const EDITIONS = ["en", "fr"] as const;
export const Edition = z.enum(EDITIONS);
export type Edition = z.infer<typeof Edition>;

/** Description text, required in every interface language. */
export const LocalizedText = z.object({ fr: z.string().min(1), en: z.string().min(1) });
export type LocalizedText = z.infer<typeof LocalizedText>;

/**
 * Text coming from the book itself (names, titles, terms).
 * A plain string when identical in every edition, otherwise one value per edition.
 */
export const EditionText = z.union([
  z.string().min(1),
  z.object({ en: z.string().min(1), fr: z.string().min(1) }),
]);
export type EditionText = z.infer<typeof EditionText>;

const BookId = z.string().regex(/^[a-z][a-z0-9]*$/, "book id: lowercase letters and digits, starting with a letter");

/** Id of an opening section with its own title ("sovereign"); "p", "e" and "c<n>" are taken. */
const OpeningId = z
  .string()
  .regex(/^[a-z][a-z0-9]*$/, "opening section id: lowercase letters and digits, starting with a letter")
  .refine((id) => !/^(p|e|c\d+)$/.test(id), "opening section id: p, e and c<number> are reserved");

export const Book = z.object({
  id: BookId,
  title: EditionText,
  /** Number of episodes, for a TV season. */
  episodes: z.number().int().positive().optional(),
  /** Number of numbered chapters, for a book: positions "gs:c1" to "gs:c<n>". */
  chapters: z.number().int().positive().optional(),
  /** The book has a prologue ("gs:p"), before chapter 1. */
  prologue: z.boolean().optional(),
  /** The book has an epilogue ("gs:e"), after the last chapter. */
  epilogue: z.boolean().optional(),
  /** Opening sections with their own title, before the prologue ("da:sovereign"). */
  opening: z.array(OpeningId).optional(),
});
export type Book = z.infer<typeof Book>;

const Hex = z.string().regex(/^#[0-9a-f]{6}$/i);

/**
 * What a group is. The same notions recur across series:
 * family (Stark, Weasley, Augustus), school-house (Gryffindor, House Mars at the Institute),
 * side (a power or camp in a war: the Society, the Solar Republic),
 * faction (Night's Watch, Order of the Phoenix, Sons of Ares), institution (Small Council, Ministry),
 * caste (a social rank; Red Rising's Colors stay in `colors` for now),
 * people (a people or culture: Dothraki, Northmen, Free Folk).
 */
export const GROUP_KINDS = ["family", "school-house", "side", "faction", "institution", "caste", "people"] as const;
export const GroupKind = z.enum(GROUP_KINDS);
export type GroupKind = z.infer<typeof GroupKind>;

const GroupRef = z.object({
  id: z.string().regex(/^[a-z0-9-]+$/),
  name: EditionText,
  kind: GroupKind,
  /** Color used to tint its members' cards (families only), when the series has no colors. */
  hex: Hex.optional(),
});
export type GroupRef = z.infer<typeof GroupRef>;

export const Series = z.object({
  id: z.string(),
  title: EditionText,
  author: z.string(),
  /** Novels or a TV show: only changes the wording ("book" or "season"). */
  medium: z.enum(["books", "tv"]).default("books"),
  /** In reading order (seasons, for a TV show). */
  books: z.array(Book).min(1),
  colors: z.array(
    z.object({
      id: z.string(),
      name: EditionText,
      hex: z.string().regex(/^#[0-9a-f]{6}$/i),
      /** Word that marks this color in names, e.g. "au" for Gold; may differ per edition. */
      particle: EditionText.optional(),
    }),
  ),
  /**
   * Groups a character can belong to (families, factions…), short form: id, name, kind, color.
   * A group may instead have its own sheet in groups/<id>.yaml. See docs/data.md.
   */
  groups: z.array(GroupRef).default([]),
  /**
   * How this series names each line of the card, when it differs from the default
   * (Famille, Maison, Allégeance, Fonction, Caste). E.g. family: { fr: Maison, en: House }.
   */
  groupLabels: z
    .object({ family: LocalizedText, schoolHouse: LocalizedText, side: LocalizedText, allegiance: LocalizedText, office: LocalizedText, caste: LocalizedText, people: LocalizedText })
    .partial()
    .default({}),
  /**
   * Universe vocabulary that differs between editions (e.g. Howlers), referenced
   * from descriptions with a {term:id} marker and replaced for the reader's edition.
   */
  terms: z.array(z.object({ id: z.string().regex(/^[a-z0-9-]+$/), name: EditionText })).default([]),
});
export type Series = z.infer<typeof Series>;

/** The character's role in the storytelling, outside the story itself. */
export const ROLES = ["protagonist", "narrator"] as const;
export const Role = z.enum(ROLES);
export type Role = z.infer<typeof Role>;

/** Family and personal links. The label is chosen from the target's point of view ("Wife: Eo"). */
export const RELATION_TYPES = ["spouse", "parent", "child", "sibling", "mentor", "student"] as const;
export const RelationType = z.enum(RELATION_TYPES);
export type RelationType = z.infer<typeof RelationType>;

/** Only used to pick gendered labels (époux/épouse); optional. */
export const Gender = z.enum(["f", "m"]);
export type Gender = z.infer<typeof Gender>;

/** Wraps a value with the book from which the reader knows it. */
/**
 * Where a piece of information becomes known: a book ("gs", its start), one of its sections
 * ("gs:c12", "gs:p", "gs:e", "da:sovereign") or an episode ("s03e09").
 * Whether the position exists in the series is checked by validate.ts.
 */
const Label = z.string().regex(/^[a-z][a-z0-9]*(:[a-z][a-z0-9]*)?$/, 'position: a book id, optionally followed by ":" and a section ("gs:c12")');

const dated = <T extends z.ZodType>(value: T) => z.object({ value, since: Label });

/**
 * A dated link that may end (a house, an allegiance, a title). `until` is the unit where it ends;
 * "unknown" means it ended at a date not filled in yet: the link stays hidden until then.
 */
const ranged = <T extends z.ZodType>(value: T) => dated(value).extend({ until: Label.optional() });

/** Text in one or both interface languages (drafts may have only one). */
const PartialText = z
  .object({ fr: z.string().min(1).optional(), en: z.string().min(1).optional() })
  .refine((t) => t.fr || t.en, "needs at least one language");

/**
 * A dated fact. A draft ("à réécrire") is temporary text that must be rewritten
 * before the site is public; it may exist in one language only.
 */
const Fact = dated(PartialText)
  .extend({ draft: z.boolean().optional() })
  .refine((f) => f.draft || (f.value.fr && f.value.en), "a fact needs fr and en unless it is a draft");

/**
 * How a character entered a group: born into it, married into it, adopted, sworn to it,
 * sorted into it (a school house), or appointed to it (an office). Optional.
 */
export const MEMBERSHIP_WAYS = ["birth", "marriage", "adoption", "sworn", "sorted", "office"] as const;
export const MembershipWay = z.enum(MEMBERSHIP_WAYS);
export type MembershipWay = z.infer<typeof MembershipWay>;

/** A dated link between a character and a group; `until` as for ranged entries. */
const Membership = z.object({ group: z.string(), how: MembershipWay.optional(), since: Label, until: Label.optional() });
export type Membership = z.infer<typeof Membership>;

export const Character = z.object({
  id: z.string().regex(/^[a-z0-9-]+$/),
  /**
   * Sheet from the old base, not reviewed yet: before any change, it is rewritten from scratch
   * (only its id and portrait are kept) and loses this marker. See docs/data.md.
   */
  legacy: z.literal(true).optional(),
  /** Book where the character first appears. */
  introduced: Label,
  names: z.array(dated(EditionText)).min(1),
  aliases: z.array(dated(EditionText)).default([]),
  /** Required only when the series declares colors (castes in Red Rising). */
  colors: z.array(dated(z.string())).default([]),
  gender: Gender.optional(),
  roles: z.array(dated(Role)).default([]),
  /** Groups the character belongs to, each with how and when. See docs/data.md. */
  memberships: z.array(Membership).default([]),
  /** Rank, function or title as written in the books (e.g. Lancer). */
  titles: z.array(ranged(EditionText)).default([]),
  /**
   * A relation may end (`until`: shown under "Formerly", like a dissolved marriage) or turn out false
   * (`disproved`: struck through from then on, like Ned as Jon's father). Not both.
   */
  relations: z
    .array(
      ranged(z.object({ type: RelationType, target: z.string() }))
        .extend({ disproved: Label.optional() })
        .refine((r) => !(r.until && r.disproved), "a relation either ends (until) or is disproved, not both"),
    )
    .default([]),
  facts: z.array(Fact).default([]),
  death: dated(LocalizedText).optional(),
  /**
   * Photo in public/portraits/<series>/<file>. x and y place the center of the face (0 to 1, from the
   * top left), ratio is the image's width / height: the card crops around the face.
   */
  portrait: z.object({ file: z.string(), x: z.number().min(0).max(1), y: z.number().min(0).max(1), ratio: z.number().positive() }).optional(),
});
export type Character = z.infer<typeof Character>;

/**
 * A character file as written: `introduced` may be left out when the character has appearances
 * (data/<series>/appearances/<book>.yaml), from which it is then deduced.
 */
export const CharacterFile = Character.extend({ introduced: Label.optional() });

/**
 * Characters present in each section of a book, in data/<series>/appearances/<book>.yaml:
 * section ("p", "c12", "e", "sovereign") -> character ids. Filled from what happens in the chapter,
 * under the identity the reader perceives (a disguised character is noted under the disguise).
 */
export const Appearances = z.record(z.string(), z.array(z.string().regex(/^[a-z0-9-]+$/)));

/**
 * A group with its own sheet, in data/<series>/groups/<id>.yaml: everything a short GroupRef says,
 * plus dated information. Same dating rules as a character; texts written in our own words.
 */
export const Group = GroupRef.extend({
  /** Unit where the group is first mentioned; absent = known from the very start. */
  introduced: Label.optional(),
  /** Region, as written in the work (e.g. the North). */
  region: EditionText.optional(),
  /** Motto, e.g. Winter Is Coming. */
  words: z.array(dated(EditionText)).default([]),
  /** Description of the coat of arms, in our own words. */
  sigil: z.array(dated(LocalizedText)).default([]),
  /** Seats; a seat can be lost (Winterfell, taken by the Boltons). */
  seats: z.array(ranged(EditionText)).default([]),
  /** Groups this one answers to (liege houses), by id. */
  overlords: z.array(ranged(z.string())).default([]),
  facts: z.array(Fact).default([]),
});
export type Group = z.infer<typeof Group>;
