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

export const Book = z.object({
  id: BookId,
  title: EditionText,
  /** Number of episodes, for a TV season. */
  episodes: z.number().int().positive().optional(),
});
export type Book = z.infer<typeof Book>;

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
  /** Noble or family houses, e.g. Augustus. */
  houses: z.array(z.object({ id: z.string(), name: EditionText, hex: z.string().regex(/^#[0-9a-f]{6}$/i).optional() })).default([]),
  /** Factions and allegiances, e.g. Sons of Ares. */
  allegiances: z.array(z.object({ id: z.string(), name: EditionText })).default([]),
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
const dated = <T extends z.ZodType>(value: T) => z.object({ value, since: BookId });

/**
 * A dated link that may end (a house, an allegiance, a title). `until` is the unit where it ends;
 * "unknown" means it ended at a date not filled in yet: the link stays hidden until then.
 */
const ranged = <T extends z.ZodType>(value: T) => dated(value).extend({ until: BookId.optional() });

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

export const Character = z.object({
  id: z.string().regex(/^[a-z0-9-]+$/),
  /** Book where the character first appears. */
  introduced: BookId,
  names: z.array(dated(EditionText)).min(1),
  aliases: z.array(dated(EditionText)).default([]),
  /** Required only when the series declares colors (castes in Red Rising). */
  colors: z.array(dated(z.string())).default([]),
  gender: Gender.optional(),
  roles: z.array(dated(Role)).default([]),
  houses: z.array(ranged(z.string())).default([]),
  allegiances: z.array(ranged(z.string())).default([]),
  /** Rank, function or title as written in the books (e.g. Lancer). */
  titles: z.array(ranged(EditionText)).default([]),
  relations: z.array(dated(z.object({ type: RelationType, target: z.string() }))).default([]),
  facts: z.array(Fact).default([]),
  death: dated(LocalizedText).optional(),
});
export type Character = z.infer<typeof Character>;

/**
 * A house (or family) with its own sheet, in data/<series>/houses/<id>.yaml.
 * Same dating rules as a character; texts written in our own words.
 */
export const House = z.object({
  id: z.string().regex(/^[a-z0-9-]+$/),
  name: EditionText,
  /** Color used to tint its members' cards when the series has no colors. */
  hex: z.string().regex(/^#[0-9a-f]{6}$/i).optional(),
  /** Unit where the house is first mentioned; absent = known from the very start. */
  introduced: BookId.optional(),
  /** Region, as written in the work (e.g. the North). */
  region: EditionText.optional(),
  /** Motto, e.g. Winter Is Coming. */
  words: z.array(dated(EditionText)).default([]),
  /** Description of the coat of arms, in our own words. */
  sigil: z.array(dated(LocalizedText)).default([]),
  /** Seats; a seat can be lost (Winterfell, taken by the Boltons). */
  seats: z.array(ranged(EditionText)).default([]),
  /** Liege houses, by id. */
  overlords: z.array(ranged(z.string())).default([]),
  facts: z.array(Fact).default([]),
});
export type House = z.infer<typeof House>;
