import { readdirSync, readFileSync } from "node:fs";
import { join, relative } from "node:path";
import { describe, expect, it } from "vitest";
import { loadAll } from "../load";
import { validateAll } from "../validateAll";

const root = join(import.meta.dirname, "../../..");

/** Lit les YAML de /data avec fs, comme le fera le script de build, au format de import.meta.glob. */
function readDataFiles(): Record<string, string> {
  const files: Record<string, string> = {};
  for (const entry of readdirSync(join(root, "data"), { recursive: true, withFileTypes: true })) {
    if (!entry.isFile() || !entry.name.endsWith(".yaml")) continue;
    const fullPath = join(entry.parentPath, entry.name);
    files[`/${relative(root, fullPath)}`] = readFileSync(fullPath, "utf8");
  }
  return files;
}

describe("validateAll", () => {
  it("returns nothing when there are no files", () => {
    expect(validateAll({})).toEqual([]);
  });

  it("names the file when a series is invalid", () => {
    expect(() => validateAll({ "/data/test/series.yaml": "id: test" })).toThrow("/data/test/series.yaml");
  });

  it("gives the same result from files read by Node as from Vite", () => {
    expect(validateAll(readDataFiles())).toEqual(loadAll());
  });

  it("fills in the Zod defaults, so the result can be written to JSON", () => {
    const [{ characters }] = validateAll(readDataFiles());
    expect(characters.every((c) => Array.isArray(c.facts) && Array.isArray(c.relations))).toBe(true);
  });
});

describe("appearances", () => {
  const series = "id: t\ntitle: T\nauthor: A\nbooks:\n  - { id: one, title: One, prologue: true, chapters: 3 }\n  - { id: two, title: Two }\ncolors: []\n";
  const hero = (extra = "") => `id: hero\n${extra}names:\n  - { value: Hero, since: one }\n`;
  const load = (files: Record<string, string>) => validateAll({ "/data/t/series.yaml": series, ...files });

  it("deduces introduced from the first appearance, and lists appearances in reading order", () => {
    const [loaded] = load({ "/data/t/characters/hero.yaml": hero(), "/data/t/appearances/one.yaml": "c3: [hero]\np: [hero]\n" });
    expect(loaded.characters[0].introduced).toBe("one:p");
    expect(loaded.appearances.hero).toEqual(["one:p", "one:c3"]);
  });
  it("keeps a written introduced that is not after the first appearance", () => {
    const [loaded] = load({ "/data/t/characters/hero.yaml": hero("introduced: one\n"), "/data/t/appearances/one.yaml": "c2: [hero]\n" });
    expect(loaded.characters[0].introduced).toBe("one");
  });
  it("rejects an appearance before the written introduced", () => {
    expect(() => load({ "/data/t/characters/hero.yaml": hero("introduced: one:c3\n"), "/data/t/appearances/one.yaml": "c1: [hero]\n" })).toThrow(/before "introduced"/);
  });
  it("needs introduced or appearances", () => {
    expect(() => load({ "/data/t/characters/hero.yaml": hero() })).toThrow(/needs "introduced"/);
  });
  it("rejects an unknown section, book or character", () => {
    expect(() => load({ "/data/t/characters/hero.yaml": hero(), "/data/t/appearances/one.yaml": "c9: [hero]\n" })).toThrow(/unknown section "c9"/);
    expect(() => load({ "/data/t/characters/hero.yaml": hero("introduced: one\n"), "/data/t/appearances/nine.yaml": "c1: [hero]\n" })).toThrow(/named after its id/);
    expect(() => load({ "/data/t/characters/hero.yaml": hero(), "/data/t/appearances/one.yaml": "c1: [hero, ghost]\n" })).toThrow(/unknown character "ghost"/);
  });
});
