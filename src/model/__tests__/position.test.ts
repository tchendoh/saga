import { describe, expect, it } from "vitest";
import { effectivePosition, firstUnit, isVisible, labelIndex, units } from "../position";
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
  houses: [],
  allegiances: [],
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
  it("throws on an unknown book", () => {
    expect(() => isVisible(series, "four", 1)).toThrow(/Unknown book/);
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
