import type { Book, Series } from "./schema.ts";

/**
 * Position in the series, as an index in its list of units:
 * - books: each book's start, followed by its sections (opening sections, prologue, chapters, epilogue),
 *   in reading order; 0 = start of the first book (convention "visible from");
 * - TV: the episodes, in airing order; 0 = after the first episode (convention "happens in").
 * The number of units = past the end ("spoil everything").
 */
export type Position = number;

export type SpoilerLevel = "none" | "finished" | "all";

const two = (n: number) => String(n).padStart(2, "0");

/** Episode code, e.g. "s03e09" for season "s03", episode 9. */
export function episodeId(seasonId: string, episode: number): string {
  return `${seasonId}e${two(episode)}`;
}

/**
 * Sections of a book, in reading order: opening sections ("sovereign"), prologue ("p"),
 * chapters ("c1"…), epilogue ("e"). Empty when the book declares none.
 */
export function sections(book: Book): string[] {
  const chapters = Array.from({ length: book.chapters ?? 0 }, (_, i) => `c${i + 1}`);
  return [...(book.opening ?? []), ...(book.prologue ? ["p"] : []), ...chapters, ...(book.epilogue ? ["e"] : [])];
}

/** The book a label belongs to ("gs:c12" -> "gs"). */
export function bookOf(label: string): string {
  return label.split(":")[0];
}

/**
 * Every unit id, in order. Books: each book ("gs" = its start), then its sections ("gs:p", "gs:c1"…).
 * TV: every episode of every season.
 */
export function units(series: Series): string[] {
  if (series.medium === "books") return series.books.flatMap((book) => [book.id, ...sections(book).map((s) => `${book.id}:${s}`)]);
  return series.books.flatMap((season) => Array.from({ length: season.episodes ?? 0 }, (_, i) => episodeId(season.id, i + 1)));
}

export function bookIndex(series: Series, bookId: string): number {
  const index = series.books.findIndex((book) => book.id === bookId);
  if (index === -1) throw new Error(`Unknown book "${bookId}" in series "${series.id}"`);
  return index;
}

/**
 * Index of a `since` label among the units.
 * Books: a book ("gs", its start) or one of its sections ("gs:c12").
 * On TV, a label may be an episode ("s03e09") or a whole season ("s03"):
 * a season-only label means "somewhere in that season", so it counts as its last episode.
 */
export function labelIndex(series: Series, label: string): number {
  if (series.medium === "books") {
    const index = units(series).indexOf(label);
    if (index === -1) throw new Error(`Unknown position "${label}" in series "${series.id}"`);
    return index;
  }
  const all = units(series);
  const episode = all.indexOf(label);
  if (episode !== -1) return episode;
  const season = series.books[bookIndex(series, label)];
  return all.indexOf(episodeId(season.id, season.episodes ?? 0));
}

/** The season an episode belongs to ("s03e09" -> "s03"). */
export function seasonOf(episode: string): string {
  return episode.replace(/e\d+$/, "");
}

/** Where a reader starts a book: its first section (opening section, prologue or chapter 1), or the book itself when it declares none. */
export function bookStart(book: Book): string {
  const first = sections(book)[0];
  return first ? `${book.id}:${first}` : book.id;
}

/** Where a new reader or viewer starts: the first section of the first book, or the first episode watched. */
export function firstUnit(series: Series): string {
  return series.medium === "books" ? bookStart(series.books[0]) : units(series)[0];
}

/**
 * Position actually used for filtering, given the current unit and the spoiler level.
 * Books: the book being read; "finished" adds what it reveals.
 * TV: the last episode watched; "finished" adds the rest of its season.
 */
export function effectivePosition(series: Series, current: string, level: SpoilerLevel): Position {
  if (level === "all") return units(series).length;
  if (series.medium === "books") {
    if (level === "none") return labelIndex(series, current);
    const next = series.books[bookIndex(series, bookOf(current)) + 1];
    return next ? labelIndex(series, next.id) : units(series).length;
  }
  return level === "finished" ? labelIndex(series, seasonOf(current)) : labelIndex(series, current);
}

/**
 * First position where a piece of information labelled `since` is shown.
 * - A book alone ("gs") is shown from the start of that book.
 * - A section ("gs:c30") says where it happens: hidden while reading that section, shown from the next one.
 *   Exception: the section where the character (or group) appears, given as `introduced`. They must be
 *   findable while that section is read, with what the reader learns on meeting them.
 * - TV: the episode where it happens, shown once that episode is watched.
 */
export function visibleFrom(series: Series, since: string, introduced?: string): Position {
  const index = labelIndex(series, since);
  if (series.medium !== "books" || !since.includes(":") || since === introduced) return index;
  return index + 1;
}

/**
 * Whether a piece of information labelled `since` is shown at this position (see visibleFrom).
 * A reader who has not chosen a chapter is at the start of the book ("chapter not specified"):
 * they see every character who appears in that book, but nothing of what happens in it.
 */
export function isVisible(series: Series, since: string, position: Position, introduced?: string): boolean {
  if (visibleFrom(series, since, introduced) <= position) return true;
  return series.medium === "books" && since === introduced && since.includes(":") && position === labelIndex(series, bookOf(since));
}

/**
 * Whether a character introduced at `introducedIndex` is new in the current unit:
 * anywhere in the book being read, or in the episode just watched.
 */
export function isNewIn(series: Series, introducedIndex: Position, current: string): boolean {
  if (introducedIndex === 0) return false;
  if (series.medium !== "books") return introducedIndex === labelIndex(series, current);
  const start = labelIndex(series, bookOf(current));
  const next = series.books[bookIndex(series, bookOf(current)) + 1];
  const end = next ? labelIndex(series, next.id) : units(series).length;
  return introducedIndex >= start && introducedIndex < end;
}

/** Label kept in the reader's settings for a position, so it survives new chapters being declared. */
export function positionLabel(series: Series, position: Position): string {
  return units(series)[position] ?? END;
}

/**
 * Position from a label kept in the settings. Older settings kept a number: for books, it was a book index.
 * An unknown label (data changed since) counts as the start, so its new information shows again.
 */
export function storedPosition(series: Series, stored: string | number): Position {
  if (typeof stored === "number") {
    if (series.medium !== "books") return stored;
    const book = series.books[stored];
    return book ? labelIndex(series, book.id) : units(series).length;
  }
  if (stored === END) return units(series).length;
  try {
    return labelIndex(series, stored);
  } catch {
    return 0;
  }
}

/** Label for a position past the end ("spoil everything"). */
const END = "end";
