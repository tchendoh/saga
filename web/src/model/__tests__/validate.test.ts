import { describe, expect, it } from "vitest";
import { Character, Group, type Series } from "../schema";
import { checkCharacter, checkGroup } from "../validate";

const series: Series = {
  id: "test",
  title: "Test",
  author: "Someone",
  medium: "books",
  books: [
    { id: "one", title: "One" },
    { id: "two", title: "Two" },
  ],
  colors: [{ id: "red", name: "Red", hex: "#e5534b" }],
  groups: [],
  groupLabels: {},
  terms: [{ id: "howlers", name: "Howlers" }],
};

const valid = {
  id: "hero",
  introduced: "one",
  names: [{ value: "Hero", since: "one" }],
  colors: [{ value: "red", since: "one" }],
};

const check = (overrides: object) => checkCharacter(series, Character.parse({ ...valid, ...overrides }));

describe("checkCharacter", () => {
  it("accepts a valid character", () => {
    expect(check({})).toEqual([]);
  });

  it("accepts a fact that uses a known term", () => {
    expect(check({ facts: [{ since: "one", value: { fr: "Un des {term:howlers}.", en: "One of the {term:howlers}." } }] })).toEqual([]);
  });

  it("rejects a fact or death that uses an unknown term", () => {
    const problems = check({
      facts: [{ since: "one", value: { fr: "{term:nope}", en: "x" } }],
      death: { since: "two", value: { fr: "x", en: "{term:gone}" } },
    });
    expect(problems).toEqual([
      expect.stringMatching(/facts\[0\]\.fr uses unknown term "nope"/),
      expect.stringMatching(/death\.en uses unknown term "gone"/),
    ]);
  });

  it("rejects a fact revealed before the character is introduced", () => {
    const problems = check({
      introduced: "two",
      names: [{ value: "Hero", since: "two" }],
      colors: [{ value: "red", since: "two" }],
      facts: [{ since: "one", value: { fr: "x", en: "x" } }],
    });
    expect(problems).toEqual([expect.stringMatching(/facts\[0\] is revealed before/)]);
  });

  it("rejects a death revealed in the book where the character is introduced", () => {
    const problems = check({ death: { since: "one", value: { fr: "x", en: "x" } } });
    expect(problems).toEqual([expect.stringMatching(/death must be revealed after/)]);
  });

  it("accepts a death revealed in a later book", () => {
    expect(check({ death: { since: "two", value: { fr: "x", en: "x" } } })).toEqual([]);
  });

  it("requires a name or an alias visible from the introduction", () => {
    const problems = check({ names: [{ value: "Hero", since: "two" }] });
    expect(problems).toEqual([expect.stringMatching(/needs at least one names or aliases entry/)]);
  });

  it("rejects an unknown book or color", () => {
    const problems = check({ facts: [{ since: "nine", value: { fr: "x", en: "x" } }], colors: [{ value: "blue", since: "one" }] });
    expect(problems).toContainEqual(expect.stringMatching(/unknown position "nine"/));
    expect(problems).toContainEqual(expect.stringMatching(/"blue" is not a known color/));
  });

  it("rejects a description missing a language (Zod)", () => {
    expect(() => Character.parse({ ...valid, facts: [{ since: "one", value: { fr: "x" } }] })).toThrow();
  });

  it("requires a color when the series declares colors", () => {
    expect(check({ colors: [] })).toEqual([expect.stringMatching(/needs at least one colors entry/)]);
  });

  it("accepts a character without colors when the series has none", () => {
    const { colors: _colors, ...noColors } = valid;
    expect(checkCharacter({ ...series, colors: [] }, Character.parse(noColors))).toEqual([]);
  });
});

describe("checkGroup", () => {
  const withHouses: Series = { ...series, groups: [{ id: "stark", name: "Stark", kind: "family" }, { id: "tully", name: "Tully", kind: "family" }] };
  const house = (overrides: object) => checkGroup(withHouses, Group.parse({ id: "stark", name: "Stark", kind: "family", ...overrides }));

  it("accepts a house sheet with dated words, seats and overlords", () => {
    expect(house({ words: [{ value: "Winter", since: "one" }], seats: [{ value: "Home", since: "one", until: "two" }], overlords: [{ value: "tully", since: "two" }] })).toEqual([]);
  });
  it("rejects information revealed before the house is introduced", () => {
    expect(house({ introduced: "two", words: [{ value: "Winter", since: "one" }] })).toEqual([expect.stringMatching(/before the group is introduced/)]);
  });
  it("rejects an unknown overlord", () => {
    expect(house({ overlords: [{ value: "nobody", since: "one" }] })).toEqual([expect.stringMatching(/not a known group/)]);
  });
});

describe("checkCharacter with chapters", () => {
  const chaptered: Series = { ...series, books: [{ id: "one", title: "One", chapters: 3 }, { id: "two", title: "Two" }] };
  const checkIn = (overrides: object) => checkCharacter(chaptered, Character.parse({ ...valid, ...overrides }));

  it("accepts a character appearing in a chapter, named from the book's start", () => {
    expect(checkIn({ introduced: "one:c2" })).toEqual([]);
  });
  it("accepts a death in the chapter where the character appears", () => {
    expect(checkIn({ introduced: "one:c2", death: { since: "one:c2", value: { fr: "Mort.", en: "Dead." } } })).toEqual([]);
  });
  it("rejects a death dated from the book alone in the book of introduction", () => {
    const problems = checkIn({ introduced: "one:c2", death: { since: "one", value: { fr: "Mort.", en: "Dead." } } });
    expect(problems).toContainEqual(expect.stringMatching(/death must be revealed after/));
  });
  it("rejects a chapter the book does not have", () => {
    expect(checkIn({ introduced: "one:c4" })).toContainEqual(expect.stringMatching(/unknown position "one:c4"/));
  });
});

