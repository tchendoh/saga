import { describe, expect, it } from "vitest";
import { Character, Series } from "../schema";
import { checkCharacter } from "../validate";
import { groupViews, viewCharacter } from "../view";

const series = Series.parse({
  id: "test",
  title: "Test",
  author: "Someone",
  books: [
    { id: "one", title: "One" },
    { id: "two", title: "Two" },
  ],
  colors: [{ id: "red", name: "Red", hex: "#e5534b" }],
  groups: [
    { id: "mars", name: "Mars", kind: "family" },
    { id: "rebels", name: { en: "Rebels", fr: "Rebelles" }, kind: "faction" },
  ],
});

const base = (id: string, introduced: string) => ({
  id,
  introduced,
  names: [{ value: id[0].toUpperCase() + id.slice(1), since: introduced }],
  colors: [{ value: "red", since: introduced }],
});

const hero = Character.parse({
  ...base("hero", "one"),
  gender: "m",
  memberships: [
    { group: "mars", how: "birth", since: "one" },
    { group: "rebels", since: "two" },
  ],
  titles: [{ value: { en: "Lancer", fr: "Lancier" }, since: "two" }],
  relations: [
    { value: { type: "spouse", target: "wife" }, since: "one" },
    { value: { type: "sibling", target: "brother" }, since: "two" },
  ],
});
const wife = Character.parse({ ...base("wife", "one"), gender: "f" });
const brother = Character.parse(base("brother", "two"));
const all = [hero, wife, brother];

describe("character details", () => {
  it("shows the family, but not yet the allegiance, title or a later relation", () => {
    const view = viewCharacter(series, hero, 0, "en", "fr", all)!;
    expect(view.groups.family?.name).toBe("Mars");
    expect(view.groups.allegiance?.name).toBeUndefined();
    expect(view.title).toBeUndefined();
    expect(view.relations).toEqual([{ type: "spouse", targetId: "wife", targetName: "Wife", targetGender: "f" }]);
    expect(view.introducedIndex).toBe(0);
  });

  it("reveals the rest in the next book, in the reader's edition", () => {
    const view = viewCharacter(series, hero, 1, "fr", "fr", all)!;
    expect(view.groups.allegiance?.name).toBe("Rebelles");
    expect(view.title).toBe("Lancier");
    expect(view.relations.map((r) => r.targetId)).toEqual(["wife", "brother"]);
  });

  it("moves an ended relation under Formerly, strikes a disproved one, and hides one whose end is unknown", () => {
    const believed = Character.parse({
      ...base("believed", "one"),
      relations: [
        { value: { type: "spouse", target: "wife" }, since: "one", until: "two" },
        { value: { type: "parent", target: "hero" }, since: "one", disproved: "two" },
        { value: { type: "sibling", target: "brother" }, since: "two", until: "unknown" },
      ],
    });
    const everyone = [...all, believed];
    const before = viewCharacter(series, believed, 0, "en", "en", everyone)!;
    expect(before.relations).toEqual([
      { type: "spouse", targetId: "wife", targetName: "Wife", targetGender: "f" },
      { type: "parent", targetId: "hero", targetName: "Hero", targetGender: "m" },
    ]);
    expect(before.formerRelations).toEqual([]);
    const after = viewCharacter(series, believed, 1, "en", "en", everyone)!;
    expect(after.relations).toEqual([{ type: "parent", targetId: "hero", targetName: "Hero", targetGender: "m", disproved: true }]);
    expect(after.formerRelations).toEqual([{ type: "spouse", targetId: "wife", targetName: "Wife", targetGender: "f" }]);
  });
});

describe("checkCharacter with details", () => {
  it("accepts valid memberships and relations", () => {
    expect(checkCharacter(series, hero, all)).toEqual([]);
  });

  it("rejects a relation that reveals a character before they are introduced", () => {
    const early = Character.parse({ ...base("early", "one"), relations: [{ value: { type: "sibling", target: "brother" }, since: "one" }] });
    expect(checkCharacter(series, early, [...all, early])).toEqual([expect.stringMatching(/revealed before "brother" is introduced/)]);
  });

  it("rejects unknown groups and relation targets", () => {
    const bad = Character.parse({
      ...base("bad", "one"),
      memberships: [{ group: "venus", since: "one" }],
      relations: [{ value: { type: "parent", target: "nobody" }, since: "one" }],
    });
    const problems = checkCharacter(series, bad, [bad]);
    expect(problems).toContainEqual(expect.stringMatching(/memberships\[0\] "venus"/));
    expect(problems).toContainEqual(expect.stringMatching(/unknown character "nobody"/));
  });

  it("rejects a relation that ends before it starts", () => {
    const backwards = Character.parse({ ...base("backwards", "one"), relations: [{ value: { type: "spouse", target: "wife" }, since: "two", until: "one" }] });
    expect(checkCharacter(series, backwards, [...all, backwards])).toContainEqual(expect.stringMatching(/relations\[0\] ends before it starts/));
  });

  it("rejects a relation disproved before it starts, or both ended and disproved", () => {
    const backwards = Character.parse({ ...base("backwards", "one"), relations: [{ value: { type: "parent", target: "wife" }, since: "two", disproved: "one" }] });
    expect(checkCharacter(series, backwards, [...all, backwards])).toContainEqual(expect.stringMatching(/relations\[0\] is disproved before it starts/));
    expect(Character.safeParse({ ...base("both", "one"), relations: [{ value: { type: "parent", target: "wife" }, since: "one", until: "two", disproved: "two" }] }).success).toBe(false);
  });
});

describe("groupViews", () => {
  const views = all.map((c) => viewCharacter(series, c, 1, "en", "fr", all)!);

  it("keeps a single group when grouping by name", () => {
    expect(groupViews(views, "name", "Other")).toEqual([{ views }]);
  });

  it("groups by family, characters without one last", () => {
    const groups = groupViews(views, "family", "Other");
    expect(groups.map((g) => g.title)).toEqual(["Mars", "Other"]);
    expect(groups[0].views.map((v) => v.id)).toEqual(["hero"]);
  });
});

describe("character known only by an alias", () => {
  // Nom révélé au deuxième tome ; avant, seul le surnom est connu.
  const masked = Character.parse({
    id: "masked",
    introduced: "one",
    names: [{ value: "Real Name", since: "two" }],
    aliases: [{ value: "Mask", since: "one" }],
    colors: [{ value: "red", since: "one" }],
  });
  const friend = Character.parse({ ...base("friend", "one"), relations: [{ value: { type: "sibling", target: "masked" }, since: "one" }] });

  it("is referred to by the alias while the name is unknown", () => {
    const view = viewCharacter(series, masked, 0, "en", "en", [masked, friend])!;
    expect(view.nameKnown).toBe(false);
    expect(view.name).toBe("Mask");
    expect(view.aliases).toEqual(["Mask"]);
    expect(viewCharacter(series, friend, 0, "en", "en", [masked, friend])!.relations[0].targetName).toBe("Mask");
  });

  it("uses the name once it is revealed", () => {
    const view = viewCharacter(series, masked, 1, "en", "en", [masked, friend])!;
    expect(view.nameKnown).toBe(true);
    expect(view.name).toBe("Real Name");
    expect(view.previousNames).toEqual([]);
  });

  it("is valid with an alias but no name at its introduction, not with neither", () => {
    expect(checkCharacter(series, masked, [masked])).toEqual([]);
    const nameless = Character.parse({ ...masked, aliases: [] });
    expect(checkCharacter(series, nameless, [nameless]).join()).toMatch(/needs at least one names or aliases entry/);
  });
});

describe("previous names", () => {
  const person = (names: string[]) =>
    Character.parse({ id: "p", introduced: "one", names: names.map((value, i) => ({ value, since: i ? "two" : "one" })), colors: [{ value: "red", since: "one" }] });

  it("hides a first name that opens the current name", () => {
    expect(viewCharacter(series, person(["Virginia", "Virginia au Augustus"]), 1, "en", "en")!.previousNames).toEqual([]);
  });

  it("keeps a real change of name", () => {
    expect(viewCharacter(series, person(["Darrow of Lykos", "Darrow au Andromedus"]), 1, "en", "en")!.previousNames).toEqual(["Darrow of Lykos"]);
  });
});
