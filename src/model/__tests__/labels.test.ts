import { describe, expect, it } from "vitest";
import { stringsFor } from "../../i18n";

describe("stringsFor", () => {
  it("uses the default names for the lines of the card", () => {
    const t = stringsFor("fr", { medium: "books", groupLabels: {} });
    expect(t.groupRoles.family).toBe("Famille");
    expect(t.groups.family).toBe("Par famille");
    expect(t.groups.side).toBe("Par camp");
  });
  it("uses the series' own name when it has one", () => {
    const t = stringsFor("fr", { medium: "tv", groupLabels: { family: { fr: "Maison", en: "House" } } });
    expect(t.groupRoles.family).toBe("Maison");
    expect(t.groups.family).toBe("Par maison");
    expect(stringsFor("en", { medium: "tv", groupLabels: { family: { fr: "Maison", en: "House" } } }).groups.family).toBe("By house");
  });
});
