import { describe, expect, it } from "vitest";
import { effectivePosition, firstUnit, isNewIn, isVisible, labelIndex, positionLabel, storedPosition, units, visibleFrom } from "../position";
import type { Series } from "../schema";

const series: Series = {
  id: "test",
  title: "Test",
  author: "Someone",
  medium: "books",
  books: [
    { id: "one", title: "One" },
    { id: "two", title: "Two" },
    { id: "three", title: "Three" },
  ],
  colors: [],
  groups: [],
  groupLabels: {},
  terms: [],
};

describe("effectivePosition", () => {
  it("stays at the current book with no spoilers", () => {
    expect(effectivePosition(series, "two", "none")).toBe(1);
  });
  it("moves to the next book when the current one is finished", () => {
    expect(effectivePosition(series, "two", "finished")).toBe(2);
  });
  it("goes past the last book when spoiling everything", () => {
    expect(effectivePosition(series, "one", "all")).toBe(3);
  });
});

describe("isVisible", () => {
  it("shows what is known from the current book or before", () => {
    expect(isVisible(series, "one", 1)).toBe(true);
    expect(isVisible(series, "two", 1)).toBe(true);
  });
  it("hides what comes later", () => {
    expect(isVisible(series, "three", 1)).toBe(false);
  });
  it("throws on an unknown position", () => {
    expect(() => isVisible(series, "four", 1)).toThrow(/Unknown position/);
  });
});

describe("chapters", () => {
  const withChapters: Series = {
    ...series,
    books: [
      { id: "one", title: "One", chapters: 2, prologue: true },
      { id: "two", title: "Two", chapters: 2, opening: ["sovereign"], prologue: true, epilogue: true },
      { id: "three", title: "Three" },
    ],
  };

  it("lists each book's start, then its sections in reading order", () => {
    expect(units(withChapters)).toEqual([
      "one", "one:p", "one:c1", "one:c2",
      "two", "two:sovereign", "two:p", "two:c1", "two:c2", "two:e",
      "three",
    ]);
  });
  it("keeps a book alone as its start, before any section", () => {
    expect(isVisible(withChapters, "two", labelIndex(withChapters, "one:c2"))).toBe(false);
    expect(isVisible(withChapters, "two", labelIndex(withChapters, "two:sovereign"))).toBe(true);
  });
  it("hides what happens in a chapter while it is read, and shows it from the next one", () => {
    const atC1 = labelIndex(withChapters, "two:c1");
    const atC2 = labelIndex(withChapters, "two:c2");
    expect(isVisible(withChapters, "two:c1", atC1)).toBe(false);
    expect(isVisible(withChapters, "two:c1", atC2)).toBe(true);
    expect(isVisible(withChapters, "two:p", atC1)).toBe(true);
  });
  it("shows a character during the chapter where they appear, with what is dated from it", () => {
    const atC1 = labelIndex(withChapters, "two:c1");
    expect(isVisible(withChapters, "two:c1", atC1, "two:c1")).toBe(true);
    expect(isVisible(withChapters, "two:c2", atC1, "two:c2")).toBe(false);
    expect(visibleFrom(withChapters, "two:c1", "two:c1")).toBe(atC1);
    expect(visibleFrom(withChapters, "two:c1")).toBe(atC1 + 1);
  });
  it("shows every character of the book, but nothing that happens in it, when no chapter is chosen", () => {
    const atStart = labelIndex(withChapters, "two");
    expect(isVisible(withChapters, "two:c2", atStart, "two:c2")).toBe(true);
    expect(isVisible(withChapters, "two:c1", atStart)).toBe(false);
    expect(isVisible(withChapters, "one:c2", atStart)).toBe(true);
  });
  it("starts a new reader at the first section of the first book", () => {
    expect(firstUnit(withChapters)).toBe("one:p");
    expect(firstUnit(series)).toBe("one");
  });
  it("moves a reader in a chapter to the next book's start when the book is finished", () => {
    expect(effectivePosition(withChapters, "one:c1", "finished")).toBe(labelIndex(withChapters, "two"));
    expect(effectivePosition(withChapters, "one:c1", "none")).toBe(labelIndex(withChapters, "one:c1"));
  });
  it("shows what happens in a book's last chapter from the next book's start", () => {
    expect(visibleFrom(withChapters, "one:c2")).toBe(labelIndex(withChapters, "two"));
  });
  it("moves to the next book's start when the current one is finished", () => {
    expect(effectivePosition(withChapters, "one", "finished")).toBe(labelIndex(withChapters, "two"));
    expect(effectivePosition(withChapters, "three", "finished")).toBe(units(withChapters).length);
  });
  it("throws on a section the book does not have", () => {
    expect(() => labelIndex(withChapters, "one:c3")).toThrow(/Unknown position/);
    expect(() => labelIndex(withChapters, "one:e")).toThrow(/Unknown position/);
    expect(() => labelIndex(withChapters, "three:c1")).toThrow(/Unknown position/);
  });
  it("counts a character introduced anywhere in the current book as new", () => {
    expect(isNewIn(withChapters, labelIndex(withChapters, "two:c2"), "two")).toBe(true);
    expect(isNewIn(withChapters, labelIndex(withChapters, "two"), "two")).toBe(true);
    expect(isNewIn(withChapters, labelIndex(withChapters, "one:c2"), "two")).toBe(false);
    expect(isNewIn(withChapters, 0, "one")).toBe(false);
  });
  it("keeps the reader's known positions as labels, and reads older numbers as book indexes", () => {
    const atC1 = labelIndex(withChapters, "two:c1");
    expect(positionLabel(withChapters, atC1)).toBe("two:c1");
    expect(storedPosition(withChapters, "two:c1")).toBe(atC1);
    expect(storedPosition(withChapters, 1)).toBe(labelIndex(withChapters, "two"));
    expect(storedPosition(withChapters, 3)).toBe(units(withChapters).length);
    const end = units(withChapters).length;
    expect(storedPosition(withChapters, positionLabel(withChapters, end))).toBe(end);
    expect(storedPosition(withChapters, "two:c9")).toBe(0);
  });
});

describe("TV series (episodes, convention \"happens in\")", () => {
  const tv: Series = {
    ...series,
    medium: "tv",
    books: [
      { id: "s01", title: "Season 1", episodes: 3 },
      { id: "s02", title: "Season 2", episodes: 2 },
    ],
  };

  it("lists every episode in order", () => {
    expect(units(tv)).toEqual(["s01e01", "s01e02", "s01e03", "s02e01", "s02e02"]);
  });
  it("shows what happens in the episodes already watched", () => {
    const afterS01E02 = effectivePosition(tv, "s01e02", "none");
    expect(isVisible(tv, "s01e02", afterS01E02)).toBe(true);
    expect(isVisible(tv, "s01e03", afterS01E02)).toBe(false);
  });
  it("treats a season-only label as the end of that season", () => {
    expect(labelIndex(tv, "s01")).toBe(2);
    expect(isVisible(tv, "s01", effectivePosition(tv, "s01e02", "none"))).toBe(false);
    expect(isVisible(tv, "s01", effectivePosition(tv, "s01e03", "none"))).toBe(true);
  });
  it("adds the rest of the season when it is finished", () => {
    expect(effectivePosition(tv, "s01e01", "finished")).toBe(2);
  });
  it("starts a new viewer after the first episode", () => {
    expect(firstUnit(tv)).toBe("s01e01");
  });
});
