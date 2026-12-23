// Importe les personnages de la série télé Game of Thrones depuis An API of Ice and Fire
// (anapioficeandfire.com) et écrit une fiche YAML par personnage dans data/game-of-thrones-tv/characters/.
//
// Usage : node scripts/import-got.ts [--dry-run]
//
// Seules les informations dont on connait la saison sont importées : nom, saison d'introduction,
// genre et maisons. Les alias, titres et morts viennent des livres et n'ont pas de saison dans l'API :
// ils sont écrits en commentaire, pour être datés à la main. Une fiche existante n'est jamais écrasée.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse, stringify } from "yaml";

const API = "https://anapioficeandfire.com/api";
const root = join(import.meta.dirname, "../..");
const seriesDir = join(root, "data/game-of-thrones-tv");
const charactersDir = join(seriesDir, "characters");

// "Season 3" dans l'API -> "s03" dans series.yaml.
const SEASONS = ["s01", "s02", "s03", "s04", "s05", "s06", "s07", "s08"];
const seasonId = (label: string) => `s${label.replace(/^Season /, "").padStart(2, "0")}`;

type ApiCharacter = {
  url: string;
  name: string;
  gender: string;
  culture: string;
  born: string;
  died: string;
  titles: string[];
  aliases: string[];
  allegiances: string[];
  tvSeries: string[];
  playedBy: string[];
};
type ApiHouse = { url: string; name: string };

const dryRun = process.argv.includes("--dry-run");

const lastPart = (url: string) => url.split("/").at(-1)!;
const slug = (text: string) =>
  text
    .normalize("NFKD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

/** Télécharge toutes les pages d'une ressource de l'API. */
async function fetchAll<T>(resource: string): Promise<T[]> {
  const all: T[] = [];
  for (let page = 1; ; page++) {
    const response = await fetch(`${API}/${resource}?page=${page}&pageSize=50`);
    if (!response.ok) throw new Error(`${resource} page ${page}: HTTP ${response.status}`);
    const items = (await response.json()) as T[];
    if (items.length === 0) return all;
    all.push(...items);
    process.stdout.write(`\r${resource}: ${all.length}`);
  }
}

// Groupes connus (series.yaml et fiches de groupe), pour ne référencer que des id valides.
const series = parse(readFileSync(join(seriesDir, "series.yaml"), "utf8")) as { groups?: { id: string }[] };
const knownHouses = new Set([
  ...(series.groups ?? []).map((g) => g.id),
  ...readdirSync(join(seriesDir, "groups")).map((f) => f.replace(/\.yaml$/, "")),
]);

// Personnages déjà importés, reconnus au numéro d'API noté en tête de fiche (# API 148, ...),
// même si la fiche a été renommée depuis.
const importedApiIds = new Set(
  readdirSync(charactersDir).flatMap((f) => readFileSync(join(charactersDir, f), "utf8").match(/^# API (\d+)/m)?.[1] ?? []),
);

const houses = await fetchAll<ApiHouse>("houses");
console.log();
// "House Stark of Winterfell" -> "stark", comme les fiches de groupe.
const houseIdByUrl = new Map(houses.map((h) => [lastPart(h.url), slug(h.name.replace(/^House /, "").replace(/ of .*$/, ""))]));

const characters = await fetchAll<ApiCharacter>("characters");
console.log();

mkdirSync(charactersDir, { recursive: true });
const usedIds = new Set<string>();
const warnings: string[] = [];
let written = 0;
let kept = 0;

for (const c of characters) {
  if (!c.name) continue;
  // Saisons où le personnage apparait, dans l'ordre de diffusion.
  const appearances = new Set(c.tvSeries.filter(Boolean).map(seasonId));
  const seasons = SEASONS.filter((s) => appearances.has(s));
  if (seasons.length === 0) continue;
  if (importedApiIds.has(lastPart(c.url))) {
    kept++;
    continue;
  }

  let id = slug(c.name);
  // Un autre personnage porte déjà cet identifiant (dans cet import ou dans une fiche existante).
  if (usedIds.has(id) || existsSync(join(charactersDir, `${id}.yaml`))) {
    warnings.push(`"${c.name}" (API ${lastPart(c.url)}): id already used, saved as ${id}-${lastPart(c.url)}`);
    id = `${id}-${lastPart(c.url)}`;
  }
  usedIds.add(id);

  const introduced = seasons[0];
  const houseIds = c.allegiances
    .map((u) => houseIdByUrl.get(lastPart(u)))
    .filter((h): h is string => {
      if (h && knownHouses.has(h)) return true;
      warnings.push(`${id}: house ${h} is not in series.yaml, skipped`);
      return false;
    });

  const sheet = {
    id,
    introduced,
    names: [{ value: c.name, since: introduced }],
    ...(c.gender === "Male" ? { gender: "m" } : c.gender === "Female" ? { gender: "f" } : {}),
    // À relire : l'API ne date pas l'allégeance (et la tire des livres), on la suppose connue dès l'introduction.
    ...(houseIds.length > 0 ? { memberships: houseIds.map((h) => ({ group: h, since: introduced })) } : {}),
  };

  // Ce que l'API sait sans le dater (surtout d'après les livres) : à reporter à la main avec la bonne saison.
  const notes = [
    `API ${lastPart(c.url)}, seasons: ${seasons.join(", ")}`,
    c.playedBy.filter(Boolean).length > 0 && `played by: ${c.playedBy.filter(Boolean).join(" | ")}`,
    c.aliases.filter(Boolean).length > 0 && `aliases: ${c.aliases.filter(Boolean).join(" | ")}`,
    c.titles.filter(Boolean).length > 0 && `titles: ${c.titles.filter(Boolean).join(" | ")}`,
    c.culture && `culture: ${c.culture}`,
    c.born && `born: ${c.born}`,
    c.died && `died: ${c.died}`,
  ].filter(Boolean);

  const file = join(charactersDir, `${id}.yaml`);
  if (dryRun) console.log(`${id} | ${c.name} | ${seasons.join(" ")} | ${c.playedBy.filter(Boolean).join(", ")}`);
  else writeFileSync(file, `${notes.map((n) => `# ${n}`).join("\n")}\n${stringify(sheet)}`);
  written++;
}

console.log(`${written} ${dryRun ? "to write (dry run)" : "written"}, ${kept} already imported`);
if (warnings.length > 0) console.log(`Warnings:\n- ${warnings.join("\n- ")}`);
