import { describe, expect, it } from "vitest";
import { applyText, buildQueue } from "../../../scripts/editor";

const files = {
  "/data/test/series.yaml": "id: test\ntitle: Test\nauthor: Someone\nmedium: tv\nbooks:\n  - { id: s01, title: Season 1, episodes: 10 }\ncolors: []\n",
  "/data/test/characters/ned.yaml":
    "# death: s01e09 Baelor\nid: ned\nintroduced: s01e01\nnames:\n  - value: Ned\n    since: s01e01\nfacts:\n  - since: s01e01\n    draft: true\n    value:\n      fr: Brouillon.\n",
  "/data/test/groups/stark.yaml": "id: stark\nname: Stark\nkind: family\nwords:\n  - value: Winter Is Coming\n    since: s01e01\n",
};

describe("editor queue", () => {
  const queue = buildQueue(files);
  it("lists drafts, described deaths and words without French", () => {
    expect(queue.map((i) => i.kind).sort()).toEqual(["death", "draft", "words"]);
    expect(queue.find((i) => i.kind === "death")!.since).toBe("s01e09");
  });
  it("writes a death, rewrites a draft and translates words", () => {
    const death = applyText(files["/data/test/characters/ned.yaml"], queue.find((i) => i.kind === "death")!, "Exécuté.", "Executed.");
    expect(death).toContain("death:\n  since: s01e09");
    const draft = applyText(files["/data/test/characters/ned.yaml"], queue.find((i) => i.kind === "draft")!, "Seigneur.", "Lord.");
    expect(draft).not.toContain("draft");
    expect(draft).toContain("en: Lord.");
    const words = applyText(files["/data/test/groups/stark.yaml"], queue.find((i) => i.kind === "words")!, "L'hiver vient", "Winter Is Coming");
    expect(words).toContain("fr: L'hiver vient");
  });
  it("keeps a description written in one language as a draft", () => {
    const sheet = files["/data/test/characters/ned.yaml"].replace(/facts:[\s\S]*$/, "");
    const item = { ...queue.find((i) => i.kind === "draft")!, kind: "description" as const, since: "s01e01" };
    const text = applyText(sheet, item, "Petite tomboy.", "");
    expect(text).toContain("draft: true");
    expect(text).toContain("fr: Petite tomboy.");
    expect(text).not.toContain("en:");
  });
});
