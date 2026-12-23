// Complète les fiches de famille Game of Thrones (groups/<id>.yaml, kind: family) d'après l'infobox
// des maisons du Game of Thrones Wiki (Fandom) : devise (Words), région (Region) et siège principal (Seat).
// Voir docs/data.md, « Une fiche de groupe ».
//
// L'infobox décrit la situation à la FIN de la série : les seconds sièges (Bolton à Winterfell) et les
// suzerains (Stark sous les Targaryen) y sont des spoilers pour une date donnée. On ne garde donc que
// ce qui est stable ; les suzerains et les sièges perdus ou gagnés s'écrivent à la main, datés.
//
// Usage : node scripts/fandom-families.ts [--dry-run]
//
// - Un champ déjà présent dans la fiche n'est jamais modifié : on peut corriger à la main et relancer.
// - Le wiki ne date pas ces informations : on les date de la première apparition d'un membre de la
//   famille dans nos fiches, qui devient aussi l'`introduced` de la famille.
// - Le blason (Arms) n'est pas importé : il doit être décrit dans nos propres mots.
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse, parseDocument } from "yaml";

const WIKI = "https://gameofthrones.fandom.com/api.php";
const USER_AGENT = "saga-character-names/0.1 (personal project)";
const seriesDir = join(import.meta.dirname, "../../data/game-of-thrones-tv");
const groupsDir = join(seriesDir, "groups");
const dryRun = process.argv.includes("--dry-run");

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

type Page = { title: string; revisions?: { slots: { main: { "*": string } } }[] };
type Answer = { query: { redirects?: { from: string; to: string }[]; normalized?: { from: string; to: string }[]; pages: Record<string, Page> } };

async function wikitext(titles: string[]): Promise<Map<string, string | undefined>> {
  const params = new URLSearchParams({ action: "query", format: "json", redirects: "1", prop: "revisions", rvprop: "content", rvslots: "main", titles: titles.join("|") });
  const response = await fetch(`${WIKI}?${params.toString()}`, { headers: { "User-Agent": USER_AGENT } });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  const { query } = (await response.json()) as Answer;
  const follow = (list: { from: string; to: string }[] | undefined, title: string) => list?.find((r) => r.from === title)?.to ?? title;
  const pages = new Map(Object.values(query.pages).map((p) => [p.title, p.revisions?.[0]?.slots.main["*"]]));
  return new Map(titles.map((t) => [t, pages.get(follow(query.redirects, follow(query.normalized, t)))]));
}

/** Texte brut d'un champ de l'infobox. */
const field = (text: string, name: string) => text.match(new RegExp(`^\\|\\s*${name}\\s*=(.*)$`, "m"))?.[1].trim() ?? "";
/** Valeurs d'un champ, séparées par <br>, avec leur lien et la mention d'une période passée. */
function values(raw: string): { name: string; former: boolean; uncertain: boolean }[] {
  return raw
    .split(/<br\s*\/?>/i)
    .map((part) => part.trim())
    .filter(Boolean)
    .map((part) => {
      // Une note ({{Note|[[High Valyrian]]: …}}) n'est pas la valeur : on la retire avant de lire le lien.
      const clean = part.replace(/\{\{Note\|[^}]*\}\}/g, "");
      const link = clean.match(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/);
      return {
        name: (link ? (link[2] ?? link[1]) : clean.replace(/\{\{.*?\}\}/g, "")).trim().replace(/^"|"$/g, "").trim(),
        // « formerly », ou une période (« 300-303 AC ») : le lien a pris fin à une date que le wiki ne donne pas en épisode.
        former: /formerly|\d+\s*AC/i.test(part),
        // Entre accolades : lien flou ou ancien, on l'écarte.
        uncertain: part.startsWith("{"),
      };
    })
    .filter((v) => v.name && !v.uncertain);
}

// Première apparition de chaque famille : la plus ancienne appartenance d'un personnage.
const firstSeen = new Map<string, string>();
const charactersDir = join(seriesDir, "characters");
for (const f of readdirSync(charactersDir)) {
  const c = parse(readFileSync(join(charactersDir, f), "utf8")) as { memberships?: { group: string; since: string }[] };
  for (const m of c.memberships ?? []) {
    const known = firstSeen.get(m.group);
    if (!known || m.since < known) firstSeen.set(m.group, m.since);
  }
}

const sheets = readdirSync(groupsDir)
  .map((file) => ({ file, doc: parseDocument(readFileSync(join(groupsDir, file), "utf8")) }))
  .map(({ file, doc }) => ({ file, doc, data: doc.toJS() as { id: string; name: string; kind: string } & Record<string, unknown> }))
  .filter((s) => s.data.kind === "family");
// Familles dont le siège du wiki est obtenu en cours de série (Slynt, Harrenhal) : à écrire à la main, daté.
const NO_SEAT = new Set(["slynt"]);
// Pages du wiki sous un autre nom.
const PAGE_TITLES: Record<string, string> = { loraq: "House of Loraq" };

const review: string[] = [];
let updated = 0;
for (let i = 0; i < sheets.length; i += 50) {
  const batch = sheets.slice(i, i + 50);
  const titleOf = (s: (typeof batch)[number]) => PAGE_TITLES[s.data.id] ?? `House ${s.data.name}`;
  const texts = await wikitext(batch.map(titleOf));
  for (const sheet of batch) {
    const text = texts.get(titleOf(sheet));
    if (!text) {
      review.push(`${sheet.file}: no wiki page (${titleOf(sheet)})`);
      continue;
    }
    const since = firstSeen.get(sheet.data.id);
    if (!since) {
      review.push(`${sheet.file}: no member in our sheets, skipped`);
      continue;
    }
    const doc = sheet.doc;
    const missing = (key: string) => !doc.has(key);

    if (missing("introduced")) doc.set("introduced", since);
    const words = values(field(text, "Words"))[0];
    if (words && missing("words")) doc.set("words", [{ value: words.name, since }]);
    const region = values(field(text, "Region"))[0];
    // Une liste (« All historical: … ») n'est pas une région.
    if (region && !region.name.endsWith(":") && missing("region")) doc.set("region", region.name);
    // Le siège principal seulement : le premier listé, s'il n'est pas déjà perdu ni une liste.
    const seat = values(field(text, "Seat"))[0];
    if (seat && !seat.former && !seat.name.endsWith(":") && !NO_SEAT.has(sheet.data.id) && missing("seats")) doc.set("seats", [{ value: seat.name, since }]);

    if (!dryRun) writeFileSync(join(groupsDir, sheet.file), doc.toString());
    updated++;
  }
  await sleep(1000);
}

console.log(`${dryRun ? "[dry run] " : ""}${updated} families updated`);
if (review.length > 0) console.log(`\nTo review:\n- ${review.join("\n- ")}`);
