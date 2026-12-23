// Corrige les noms des fiches Game of Thrones (série télé) d'après le Game of Thrones Wiki (Fandom).
//
// Usage : node scripts/fandom-names.ts [--dry-run]
//
// Pour chaque fiche, on demande à l'API MediaWiki du wiki la page qui porte le nom actuel :
// - une redirection donne le nom utilisé dans la série (Asha Greyjoy -> Yara Greyjoy) ;
// - le lien vers le wiki français donne le nom du doublage, s'il diffère.
// Seul le premier nom de la fiche est modifié ; l'ancien est gardé en commentaire.
// Un changement de nom qui serait une révélation (Ramsay Snow -> Bolton) doit être relu à la main.
import { readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parseDocument } from "yaml";

const API = "https://gameofthrones.fandom.com/api.php";
// L'API demande d'identifier les programmes qui l'utilisent.
const USER_AGENT = "saga-character-names/0.1 (personal project)";
const dir = join(import.meta.dirname, "../../data/game-of-thrones-tv/characters");
const dryRun = process.argv.includes("--dry-run");

type Page = { title: string; missing?: string; langlinks?: { lang: string; "*": string }[] };
type Answer = { query: { redirects?: { from: string; to: string }[]; normalized?: { from: string; to: string }[]; pages: Record<string, Page> } };

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));

/** Interroge l'API pour un lot de titres (50 au plus) et renvoie, pour chaque titre, la page trouvée. */
async function lookup(titles: string[]): Promise<Map<string, Page | undefined>> {
  const params = new URLSearchParams({ action: "query", format: "json", redirects: "1", prop: "langlinks", lllang: "fr", lllimit: "max", titles: titles.join("|") });
  const response = await fetch(`${API}?${params.toString()}`, { headers: { "User-Agent": USER_AGENT } });
  if (!response.ok) throw new Error(`HTTP ${response.status}`);
  const { query } = (await response.json()) as Answer;
  const follow = (list: { from: string; to: string }[] | undefined, title: string) => list?.find((r) => r.from === title)?.to ?? title;
  const pages = new Map(Object.values(query.pages).map((p) => [p.title, p]));
  return new Map(titles.map((t) => [t, pages.get(follow(query.redirects, follow(query.normalized, t)))]));
}

const files = readdirSync(dir).filter((f) => f.endsWith(".yaml"));
const sheets = files.map((file) => {
  const doc = parseDocument(readFileSync(join(dir, file), "utf8"));
  const value = doc.getIn(["names", 0, "value"]);
  // Un nom déjà propre à chaque édition a été corrigé à la main : on n'y touche pas.
  return { file, doc, name: typeof value === "string" ? value : undefined };
});

const renamed: string[] = [];
const dubbed: string[] = [];
const missing: string[] = [];
const todo = sheets.filter((s) => s.name);

for (let i = 0; i < todo.length; i += 50) {
  const batch = todo.slice(i, i + 50);
  const found = await lookup(batch.map((s) => s.name!));
  for (const sheet of batch) {
    const page = found.get(sheet.name!);
    if (!page || page.missing !== undefined) {
      missing.push(`${sheet.file}: "${sheet.name}"`);
      continue;
    }
    const en = page.title;
    // Le titre français peut porter une précision entre parenthèses, comme les homonymes.
    const fr = page.langlinks?.find((l) => l.lang === "fr")?.["*"].replace(/\s*\(.*\)$/, "");
    if (en === sheet.name && (!fr || fr === en)) continue;

    if (en !== sheet.name) renamed.push(`${sheet.file}: ${sheet.name} -> ${en}`);
    if (fr && fr !== en) dubbed.push(`${sheet.file}: ${en} / ${fr}`);
    sheet.doc.setIn(["names", 0, "value"], fr && fr !== en ? sheet.doc.createNode({ en, fr }, { flow: true }) : en);
    if (en !== sheet.name) sheet.doc.commentBefore = `${sheet.doc.commentBefore ?? ""}\n book name: ${sheet.name}`;
    if (!dryRun) writeFileSync(join(dir, sheet.file), sheet.doc.toString());
  }
  // Une pause entre les lots, pour ne pas surcharger le wiki.
  await sleep(1000);
}

console.log(`${dryRun ? "[dry run] " : ""}${renamed.length} renamed, ${dubbed.length} with a French dub name, ${missing.length} not found`);
if (renamed.length > 0) console.log(`\nRenamed (check for spoilers):\n- ${renamed.join("\n- ")}`);
if (dubbed.length > 0) console.log(`\nFrench dub names:\n- ${dubbed.join("\n- ")}`);
if (missing.length > 0) console.log(`\nNot found on the wiki (fix by hand):\n- ${missing.join("\n- ")}`);
