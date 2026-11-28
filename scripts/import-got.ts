// Importe les personnages de Game of Thrones depuis An API of Ice and Fire (anapioficeandfire.com)
// et écrit une fiche YAML par personnage dans data/game-of-thrones/characters/.
//
// Usage : node scripts/import-got.ts [--min-books=2]
//
// Seules les informations dont on connait le tome sont importées : nom, tome d'introduction,
// genre, maisons et rôle de narrateur. Les alias, titres et morts n'ont pas de tome dans l'API :
// ils sont écrits en commentaire, pour être datés à la main. Une fiche existante n'est jamais écrasée.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse, stringify } from "yaml";

const API = "https://anapioficeandfire.com/api";
const root = join(import.meta.dirname, "..");
const seriesDir = join(root, "data/game-of-thrones");
const charactersDir = join(seriesDir, "characters");

// Numéro du tome dans l'API -> id du tome dans series.yaml (les nouvelles et les chroniques sont ignorées).
const BOOKS: Record<string, string> = { "1": "agot", "2": "acok", "3": "asos", "5": "affc", "8": "adwd" };
const BOOK_ORDER = Object.values(BOOKS);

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
  books: string[];
  povBooks: string[];
};
type ApiHouse = { url: string; name: string };

const minBooks = Number(process.argv.find((a) => a.startsWith("--min-books="))?.split("=")[1] ?? 2);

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

// Maisons connues de series.yaml, pour ne référencer que des id valides.
const series = parse(readFileSync(join(seriesDir, "series.yaml"), "utf8")) as { houses: { id: string }[] };
const knownHouses = new Set(series.houses.map((h) => h.id));

const houses = await fetchAll<ApiHouse>("houses");
console.log();
const houseIdByUrl = new Map(houses.map((h) => [lastPart(h.url), slug(h.name.replace(/^House /, ""))]));

const characters = await fetchAll<ApiCharacter>("characters");
console.log();

mkdirSync(charactersDir, { recursive: true });
const usedIds = new Set<string>();
const warnings: string[] = [];
let written = 0;
let kept = 0;

for (const c of characters) {
  if (!c.name) continue;
  // Tomes où le personnage apparait (y compris comme narrateur), dans l'ordre de lecture.
  const appearances = new Set([...c.books, ...c.povBooks].map((u) => BOOKS[lastPart(u)]).filter(Boolean));
  const books = BOOK_ORDER.filter((b) => appearances.has(b));
  if (books.length < minBooks) continue;

  let id = slug(c.name);
  if (usedIds.has(id)) {
    warnings.push(`"${c.name}" (API ${lastPart(c.url)}): id already used, saved as ${id}-${lastPart(c.url)}`);
    id = `${id}-${lastPart(c.url)}`;
  }
  usedIds.add(id);

  const introduced = books[0];
  const houseIds = c.allegiances
    .map((u) => houseIdByUrl.get(lastPart(u)))
    .filter((h): h is string => {
      if (h && knownHouses.has(h)) return true;
      warnings.push(`${id}: house ${h} is not in series.yaml, skipped`);
      return false;
    });
  const narratorBooks = BOOK_ORDER.filter((b) => c.povBooks.some((u) => BOOKS[lastPart(u)] === b));

  const sheet = {
    id,
    introduced,
    names: [{ value: c.name, since: introduced }],
    ...(c.gender === "Male" ? { gender: "m" } : c.gender === "Female" ? { gender: "f" } : {}),
    // Le rôle de narrateur commence au premier tome raconté de son point de vue.
    ...(narratorBooks.length > 0 ? { roles: [{ value: "narrator", since: narratorBooks[0] }] } : {}),
    // À relire : l'API ne date pas l'allégeance, on la suppose connue dès l'introduction.
    ...(houseIds.length > 0 ? { houses: houseIds.map((h) => ({ value: h, since: introduced })) } : {}),
  };

  // Ce que l'API sait sans le dater : à reporter à la main avec le bon tome.
  const notes = [
    `API ${lastPart(c.url)}, books: ${books.join(", ")}`,
    c.aliases.filter(Boolean).length > 0 && `aliases: ${c.aliases.filter(Boolean).join(" | ")}`,
    c.titles.filter(Boolean).length > 0 && `titles: ${c.titles.filter(Boolean).join(" | ")}`,
    c.culture && `culture: ${c.culture}`,
    c.born && `born: ${c.born}`,
    c.died && `died: ${c.died}`,
  ].filter(Boolean);

  const file = join(charactersDir, `${id}.yaml`);
  if (existsSync(file)) {
    kept++;
    continue;
  }
  writeFileSync(file, `${notes.map((n) => `# ${n}`).join("\n")}\n${stringify(sheet)}`);
  written++;
}

console.log(`${written} written, ${kept} existing kept (min books: ${minBooks})`);
if (warnings.length > 0) console.log(`Warnings:\n- ${warnings.join("\n- ")}`);
