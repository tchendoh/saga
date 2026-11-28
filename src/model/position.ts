import type { Series } from "./schema.ts";

/**
 * Position in the series, as an index in its list of units:
 * - books: the books, in reading order; 0 = start of the first book (convention "visible from");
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

/** Every unit id, in order: the books, or every episode of every season. */
export function units(series: Series): string[] {
  if (series.medium === "books") return series.books.map((book) => book.id);
  return series.books.flatMap((season) => Array.from({ length: season.episodes ?? 0 }, (_, i) => episodeId(season.id, i + 1)));
}

export function bookIndex(series: Series, bookId: string): number {
  const index = series.books.findIndex((book) => book.id === bookId);
  if (index === -1) throw new Error(`Unknown book "${bookId}" in series "${series.id}"`);
  return index;
}

/**
 * Index of a `since` label among the units.
 * On TV, a label may be an episode ("s03e09") or a whole season ("s03"):
 * a season-only label means "somewhere in that season", so it counts as its last episode.
 */
export function labelIndex(series: Series, label: string): number {
  if (series.medium === "books") return bookIndex(series, label);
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

/** Where a new reader or viewer starts: the first book, or the first episode watched. */
export function firstUnit(series: Series): string {
  return units(series)[0];
}

/**
 * Position actually used for filtering, given the current unit and the spoiler level.
 * Books: the book being read; "finished" adds what it reveals.
 * TV: the last episode watched; "finished" adds the rest of its season.
 */
export function effectivePosition(series: Series, current: string, level: SpoilerLevel): Position {
  if (level === "all") return units(series).length;
  if (series.medium === "books") {
    const index = bookIndex(series, current);
    return level === "finished" ? index + 1 : index;
  }
  return level === "finished" ? labelIndex(series, seasonOf(current)) : labelIndex(series, current);
}

/** A piece of information labelled `since` is visible once the position reaches that label. */
export function isVisible(series: Series, since: string, position: Position): boolean {
  return labelIndex(series, since) <= position;
}
