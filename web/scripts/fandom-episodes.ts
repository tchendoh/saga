// Relève, pour chaque fiche Game of Thrones (série télé), le premier épisode, l'épisode de la mort
// et les saisons d'apparition, d'après l'infobox du Game of Thrones Wiki (Fandom).
//
// Usage : node scripts/fandom-episodes.ts [--dry-run]
//
// Le wiki désigne les épisodes par leur titre ; TVmaze donne le code de chacun (s01e01).
// Le résultat est écrit en commentaire en tête de fiche, en attendant que l'app sache lire
// les épisodes : "# first seen: s01e01 Winter Is Coming", "# death: s05e10 Mother's Mercy".
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse } from "yaml";

const WIKI = "https://gameofthrones.fandom.com/api.php";
const TVMAZE = "https://api.tvmaze.com/shows/82/episodes"; // 82 : Game of Thrones sur TVmaze
const USER_AGENT = "saga-character-names/0.1 (personal project)";
const dir = join(import.meta.dirname, "../../data/game-of-thrones-tv/characters");
const dryRun = process.argv.includes("--dry-run");

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));
const two = (n: number) => String(n).padStart(2, "0");
// Les titres varient d'une source à l'autre ("Winter is Coming" / "Winter Is Coming").
const normalize = (title: string) => title.toLowerCase().replace(/[^a-z0-9]+/g, " ").trim();

// Titre d'épisode -> code (s01e01).
const episodes = (await (await fetch(TVMAZE)).json()) as { season: number; number: number; name: string }[];
const codeByTitle = new Map(episodes.map((e) => [normalize(e.name), `s${two(e.season)}e${two(e.number)}`]));

type Page = { title: string; missing?: string; revisions?: { slots: { main: { "*": string } } }[] };
type Answer = { query: { redirects?: { from: string; to: string }[]; normalized?: { from: string; to: string }[]; pages: Record<string, Page> } };

/** Texte wiki de chaque page demandée (50 titres au plus), en suivant les redirections. */
async function wikitext(titles: string[]): Promise<Map<string, string | undefined>> {
  const params = new URLSearchParams({ action: "query", format: "json", redirects: "1", prop: "revisions", rvprop: "content", rvslots: "main", titles: titles.join("|") });
  const response = await fetch(`${WIKI}?${params.toString()}`, { headers: { "User-Agent": USER_AGENT } });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  const { query } = (await response.json()) as Answer;
  const follow = (list: { from: string; to: string }[] | undefined, title: string) => list?.find((r) => r.from === title)?.to ?? title;
  const pages = new Map(Object.values(query.pages).map((p) => [p.title, p.revisions?.[0]?.slots.main["*"]]));
  return new Map(titles.map((t) => [t, pages.get(follow(query.redirects, follow(query.normalized, t)))]));
}

/** Valeur d'un champ de l'infobox, par exemple `| First = "[[Winter Is Coming]]"`. */
function field(text: string, name: string): string | undefined {
  const value = text.match(new RegExp(`^\\|\\s*${name}\\s*=(.*)$`, "m"))?.[1].trim();
  return value || undefined;
}

/** Code de l'épisode cité dans un champ ("[[Winter Is Coming]]" ou "[[Winter Is Coming (episode)|Winter Is Coming]]"). */
function episodeCode(value: string | undefined): { code?: string; title?: string } {
  const link = value?.match(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/);
  if (!link) return {};
  const title = (link[2] ?? link[1]).replace(/\s*\(episode\)$/i, "").trim();
  return { code: codeByTitle.get(normalize(title)) ?? codeByTitle.get(normalize(link[1].replace(/\s*\(episode\)$/i, ""))), title };
}

const sheets = readdirSync(dir)
  .filter((f) => f.endsWith(".yaml"))
  .map((file) => {
    const source = readFileSync(join(dir, file), "utf8");
    const names = (parse(source) as { names: { value: string | { en: string } }[] }).names;
    // Le nom le plus récent correspond au titre de la page du wiki (Ramsay Bolton, Gendry Baratheon).
    const last = names.at(-1)!.value;
    return { file, source, name: typeof last === "string" ? last : last.en };
  });

// Fiches dont la page du wiki porte un autre nom que la fiche.
const PAGE_TITLES: Record<string, string> = { "walda-frey.yaml": "Walda Bolton" };
for (const sheet of sheets) sheet.name = PAGE_TITLES[sheet.file] ?? sheet.name;

const problems: string[] = [];
let updated = 0;

for (let i = 0; i < sheets.length; i += 50) {
  const batch = sheets.slice(i, i + 50);
  const texts = await wikitext(batch.map((s) => s.name));
  for (const sheet of batch) {
    const text = texts.get(sheet.name);
    if (!text) {
      problems.push(`${sheet.file}: no wiki page for "${sheet.name}"`);
      continue;
    }
    const first = episodeCode(field(text, "First"));
    const death = episodeCode(field(text, "DeathEp"));
    const seasons = [...(field(text, "Season") ?? "").matchAll(/Season (\d)/g)].map((m) => `s${two(Number(m[1]))}`);
    if (!first.code) problems.push(`${sheet.file}: first episode not found (${field(text, "First") ?? "empty"})`);
    if (death.title && !death.code) problems.push(`${sheet.file}: death episode not recognized (${death.title})`);

    // On travaille sur le texte brut : on retire les relevés précédents (pour pouvoir relancer
    // le script), puis on ajoute les nouveaux en tête, suivis d'une ligne vide.
    const kept = sheet.source.replace(/^# (first seen|death|wiki seasons):.*\n/gm, "").replace(/^\n+/, "");
    const notes = [
      first.code && `# first seen: ${first.code} ${first.title}`,
      death.code && `# death: ${death.code} ${death.title}`,
      seasons.length > 0 && `# wiki seasons: ${[...new Set(seasons)].join(", ")}`,
    ].filter((n): n is string => Boolean(n));
    if (!dryRun) writeFileSync(join(dir, sheet.file), `${notes.join("\n")}\n\n${kept}`);
    updated++;
  }
  // Une pause entre les lots, pour ne pas surcharger le wiki.
  await sleep(1000);
}

console.log(`${dryRun ? "[dry run] " : ""}${updated} sheets updated, ${problems.length} problems`);
if (problems.length > 0) console.log(`- ${problems.join("\n- ")}`);
