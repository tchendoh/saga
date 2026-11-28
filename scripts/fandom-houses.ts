// Refait les maisons et les allégeances des fiches Game of Thrones (série télé)
// d'après l'infobox du Game of Thrones Wiki (Fandom) : champs House et Affiliation.
//
// Usage : node scripts/fandom-houses.ts [--dry-run]
//
// Chaque valeur du wiki porte une référence d'épisode ({{Ref|GOT408}} = s04e08). C'est l'épisode
// cité comme source, pas toujours celui de la révélation : on date donc au plus tôt à l'introduction
// du personnage, au plus tard à la référence. Dater trop tard ne divulgue rien ; trop tôt, oui.
// La liste des allégeances de series.yaml est remplacée par celle qu'utilisent les fiches ; une fiche de maison
// (houses/<id>.yaml) est créée pour chaque nouvelle maison, sans jamais toucher aux fiches existantes.
import { existsSync, mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse, parseDocument, stringify } from "yaml";

const WIKI = "https://gameofthrones.fandom.com/api.php";
const USER_AGENT = "saga-character-names/0.1 (personal project)";
const seriesDir = join(import.meta.dirname, "../data/game-of-thrones-tv");
const dir = join(seriesDir, "characters");
const dryRun = process.argv.includes("--dry-run");

const sleep = (ms: number) => new Promise((resolve) => setTimeout(resolve, ms));
const slug = (text: string) =>
  text
    .normalize("NFKD")
    .replace(/[̀-ͯ]/g, "")
    .toLowerCase()
    .replace(/[^a-z0-9]+/g, "-")
    .replace(/^-|-$/g, "");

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

type Entry = { name: string; ref?: string; marriage: boolean; former: boolean };

/**
 * Valeurs d'un champ de l'infobox, séparées par <br> :
 * "[[House Tully|Tully]]{{Ref|GOT104}}<br>[[House Stark|Stark]]{{Ref|GOT101}} {{C|by marriage}}".
 */
function entries(text: string, field: string): Entry[] {
  const raw = text.match(new RegExp(`^\\|\\s*${field}\\s*=(.*)$`, "m"))?.[1].trim() ?? "";
  return raw
    .split(/<br\s*\/?>/i)
    .map((part) => part.trim())
    // Une valeur entre accolades désigne une personne ou un ancien lien flou : on l'ignore.
    .filter((part) => part && !part.startsWith("{["))
    .map((part) => {
      const link = part.match(/\[\[([^\]|]+)(?:\|([^\]]+))?\]\]/);
      // Un lien vers une sous-page ou une section ("Kingsguard#Queensguard") : on prend le texte affiché.
      const target = link && /[#/]/.test(link[1]) && link[2] ? link[2] : link?.[1];
      const name = (target ?? part.replace(/\{\{.*?\}\}/g, "")).trim();
      const ref = part.match(/\{\{Ref\|GOT(\d)(\d\d)\}\}/);
      return { name, ref: ref ? `s0${ref[1]}e${ref[2]}` : undefined, marriage: /by marriage/i.test(part), former: /formerly/i.test(part) };
    })
    .filter((e) => e.name && !/unknown|'s house$/i.test(e.name));
}

const sheets = readdirSync(dir)
  .filter((f) => f.endsWith(".yaml"))
  .map((file) => {
    const source = readFileSync(join(dir, file), "utf8");
    const data = parse(source) as { introduced: string; names: { value: string | { en: string } }[] };
    const last = data.names.at(-1)!.value;
    return { file, source, introduced: data.introduced, name: typeof last === "string" ? last : last.en };
  });
// Mêmes exceptions que fandom-episodes.ts : page du wiki sous un autre nom.
const PAGE_TITLES: Record<string, string> = { "walda-frey.yaml": "Walda Bolton" };
for (const sheet of sheets) sheet.name = PAGE_TITLES[sheet.file] ?? sheet.name;

// Fiches dont les maisons et allégeances ont été corrigées à la main : le script n'y touche plus.
// Joffrey : sa vraie filiation (Lannister) serait un spoiler. Catelyn, Selyse : le nom de mariage doit rester affiché.
// Jon, Barristan : le wiki cite un épisode bien postérieur (s08e06).
// Brynden Rivers (la Corneille à trois yeux) : la série ne révèle jamais sa lignée Targaryen.
const MANUAL = new Set(["joffrey-baratheon.yaml", "catelyn-stark.yaml", "selyse-florent.yaml", "jon-snow.yaml", "barristan-selmy.yaml", "brynden-rivers.yaml"]);

// Fonctions et institutions que le wiki range dans Affiliation : ce sont des titres, pas des allégeances.
const OFFICES = new Set(["Small Council", "City Watch of King's Landing", "Kingsguard", "Queensguard"]);

// Branches qu'on affiche comme une seule maison.
const HOUSE_MERGE: Record<string, string> = { "Baratheon of King's Landing": "Baratheon", "Baratheon of Dragonstone": "Baratheon" };

const houses = new Map<string, string>();
const allegiances = new Map<string, string>();
const review: string[] = [];

for (let i = 0; i < sheets.length; i += 50) {
  const batch = sheets.slice(i, i + 50);
  const texts = await wikitext(batch.map((s) => s.name));
  for (const sheet of batch) {
    const text = texts.get(sheet.name);
    if (!text) {
      review.push(`${sheet.file}: no wiki page`);
      continue;
    }
    // Au plus tôt à l'introduction (les codes s01e01 se comparent comme du texte).
    const since = (ref?: string) => (ref && ref > sheet.introduced ? ref : sheet.introduced);
    // Dates de fin déjà présentes dans la fiche (remplies à la main) : on les garde.
    const previous = parse(sheet.source) as Record<string, { value: string; until?: string }[] | undefined>;
    const untilOf = (field: string, id: string) => previous[field]?.find((e) => e.value === id)?.until;
    const dated = (list: Entry[], into: Map<string, string>, strip: RegExp, field: string) =>
      list
        .map((e) => {
          const branch = e.name.replace(strip, "");
          // Les branches d'une même maison sont fusionnées (Baratheon of King's Landing -> Baratheon).
          const label = field === "houses" ? (HOUSE_MERGE[branch] ?? branch) : branch;
          const id = slug(label);
          into.set(id, label);
          // Un lien passé ({{C|formerly}}) n'a pas de date de fin dans le wiki : "unknown" le masque
          // jusqu'à ce qu'on la remplisse à la main (l'afficher comme actuel serait faux : Balon fidèle aux Baratheon).
          const until = untilOf(field, id) ?? (e.former ? "unknown" : undefined);
          return { value: id, since: since(e.ref), marriage: e.marriage, until };
        })
        // Ordre chronologique ; à égalité, le nom de mariage en dernier : c'est lui qui s'affiche.
        .sort((a, b) => a.since.localeCompare(b.since) || Number(a.marriage) - Number(b.marriage))
        // Après fusion des branches (Baratheon), une maison peut revenir deux fois : on garde la première.
        .filter((e, i, list) => list.findIndex((x) => x.value === e.value) === i)
        .map(({ value, since, until }) => (until ? { value, since, until } : { value, since }));

    // « House of Loraq » : on retire aussi le « of ».
    const houseList = dated(entries(text, "House"), houses, /^House (of )?/, "houses");
    // Le champ Affiliation mélange allégeances (maisons, ordres, factions) et fonctions (Small Council…) :
    // les fonctions vont dans les titres, qui portent leur nom tel quel.
    const affiliation = entries(text, "Affiliation");
    const allegianceList = dated(affiliation.filter((e) => !OFFICES.has(e.name)), allegiances, /^$/, "allegiances");
    const titleList = affiliation
      .filter((e) => OFFICES.has(e.name))
      .map((e) => ({ value: e.name, since: since(e.ref), until: untilOf("titles", e.name) ?? (e.former ? "unknown" : undefined) }))
      .sort((a, b) => a.since.localeCompare(b.since))
      .map(({ value, since, until }) => (until ? { value, since, until } : { value, since }));
    if (houseList.length > 1) review.push(`${sheet.file}: houses ${houseList.map((h) => `${h.value}@${h.since}`).join(", ")}`);

    const doc = parseDocument(sheet.source);
    // Les valeurs des fiches corrigées à la main viennent aussi du wiki : elles sont déjà dans les listes de la série.
    if (!MANUAL.has(sheet.file)) {
      if (houseList.length > 0) doc.set("houses", houseList);
      else doc.delete("houses");
      if (allegianceList.length > 0) doc.set("allegiances", allegianceList);
      else doc.delete("allegiances");
      if (titleList.length > 0) doc.set("titles", titleList);
      else doc.delete("titles");
    }
    if (!dryRun) writeFileSync(join(dir, sheet.file), doc.toString());
  }
  await sleep(1000);
}

// La liste des allégeances : seulement ce que les fiches utilisent, triée par nom.
const seriesPath = join(seriesDir, "series.yaml");
const seriesDoc = parseDocument(readFileSync(seriesPath, "utf8"));
// Les champs ajoutés à la main (la couleur hex, par exemple) sont conservés.
const existing = (key: string) => new Map(((seriesDoc.toJS() as Record<string, { id: string }[] | undefined>)[key] ?? []).map((item) => [item.id, item]));
const asList = (map: Map<string, string>, key: string) => {
  const previous = existing(key);
  return [...map].sort((a, b) => a[1].localeCompare(b[1])).map(([id, name]) => seriesDoc.createNode({ ...previous.get(id), id, name }, { flow: true }));
};
seriesDoc.set("allegiances", asList(allegiances, "allegiances"));
// Une fiche par maison : on ne crée que celles qui manquent (les existantes ont pu être complétées à la main).
const housesDir = join(seriesDir, "houses");
if (!dryRun) mkdirSync(housesDir, { recursive: true });
for (const [id, name] of houses) {
  const file = join(housesDir, `${id}.yaml`);
  if (!existsSync(file) && !dryRun) writeFileSync(file, stringify({ id, name }));
}
if (!dryRun) writeFileSync(seriesPath, seriesDoc.toString({ lineWidth: 0 }));

console.log(`${dryRun ? "[dry run] " : ""}${houses.size} houses, ${allegiances.size} allegiances`);
if (review.length > 0) console.log(`\nTo review:\n- ${review.join("\n- ")}`);
