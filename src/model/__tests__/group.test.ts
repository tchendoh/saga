import { describe, expect, it } from "vitest";
import { viewGroup } from "../group";
import { Character, Group, type Series } from "../schema";

const series: Series = {
  id: "test",
  title: "Test",
  author: "Someone",
  medium: "books",
  books: [
    { id: "one", title: "One" },
    { id: "two", title: "Two" },
  ],
  colors: [],
  groups: [{ id: "stark", name: "Stark", kind: "family", hex: "#949ea8" }],
  groupLabels: {},
  terms: [],
};
const person = (id: string, introduced: string, memberships: object[]) =>
  Character.parse({ id, introduced, names: [{ value: id, since: introduced }], memberships });
const characters = [
  person("arya", "one", [{ group: "stark", how: "birth", since: "one" }]),
  person("catelyn", "one", [{ group: "stark", how: "marriage", since: "one" }]),
  person("bronn", "one", [{ group: "stark", how: "sworn", since: "one", until: "two" }]),
  person("late", "two", [{ group: "stark", how: "birth", since: "two" }]),
  person("secret", "one", [{ group: "stark", how: "birth", since: "two" }]),
];
const sheet = Group.parse({ id: "stark", name: "Stark", kind: "family", words: [{ value: "Winter", since: "one" }], seats: [{ value: "Home", since: "one", until: "two" }] });

describe("viewGroup", () => {
  it("sorts the members known at this position by how they belong", () => {
    const group = viewGroup(series, "stark", sheet, characters, 0, "en", "fr")!;
    expect(group.members.map((m) => m.id)).toEqual(["arya"]);
    expect(group.byMarriage.map((m) => m.id)).toEqual(["catelyn"]);
    expect(group.sworn.map((m) => m.id)).toEqual(["bronn"]);
    expect(group.words).toBe("Winter");
    expect(group.seat).toBe("Home");
  });
  it("hides members not introduced yet, and links not revealed yet", () => {
    const ids = Object.values(viewGroup(series, "stark", sheet, characters, 0, "en", "fr")!)
      .filter(Array.isArray)
      .flat()
      .map((m: { id?: string }) => m.id);
    expect(ids).not.toContain("late");
    expect(ids).not.toContain("secret");
  });
  it("moves ended links to former members, and drops a lost seat", () => {
    const group = viewGroup(series, "stark", sheet, characters, 1, "en", "fr")!;
    expect(group.former.map((m) => m.id)).toEqual(["bronn"]);
    expect(group.seat).toBeUndefined();
  });
  it("is unknown before its introduction", () => {
    expect(viewGroup(series, "stark", { ...sheet, introduced: "two" }, characters, 0, "en", "fr")).toBeNull();
  });
});
