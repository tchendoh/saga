// Refait les appartenances des fiches Game of Thrones (série télé) d'après l'infobox
// du Game of Thrones Wiki (Fandom) : champs House et Affiliation. Voir docs/data.md, « Groupes ».
//
// Usage : node scripts/fandom-groups.ts [--dry-run]
//
// - House -> famille, de naissance ou par mariage ({{C|by marriage}}).
// - Affiliation -> une maison (serment, how: sworn), une faction (Night's Watch) ou une institution
//   (Small Council, how: office). Une allégeance envers une personne va à sa famille, ou est écartée.
// Chaque valeur porte une référence d'épisode ({{Ref|GOT408}} = s04e08). C'est l'épisode cité comme
// source, pas toujours celui de la révélation : on date au plus tôt à l'introduction du personnage,
// au plus tard à la référence. Dater trop tard ne divulgue rien ; trop tôt, oui.
// Un lien passé ({{C|formerly}}) reçoit until: unknown (masqué) jusqu'à ce qu'on date sa fin à la main ;
// une date de fin déjà remplie est conservée. Les groupes nouveaux sont ajoutés : fiche groups/<id>.yaml
// pour une famille, liste courte de series.yaml pour une faction ou une institution.
import { existsSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join } from "node:path";
import { parse, parseDocument, stringify } from "yaml";

const WIKI = "https://gameofthrones.fandom.com/api.php";
const USER_AGENT = "saga-character-names/0.1 (personal project)";
const seriesDir = join(import.meta.dirname, "../../data/game-of-thrones-tv");
const dir = join(seriesDir, "characters");
const groupsDir = join(seriesDir, "groups");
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

type Membership = { group: string; how?: string; since: string; until?: string };
type Sheet = { file: string; source: string; introduced: string; name: string };

const sheets: Sheet[] = readdirSync(dir)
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

// Fiches corrigées à la main : le script n'y touche plus.
// Joffrey : sa vraie filiation (Lannister) serait un spoiler. Catelyn, Selyse : le nom de mariage doit rester affiché.
// Jon, Barristan : le wiki cite un épisode bien postérieur (s08e06).
// Brynden Rivers (la Corneille à trois yeux) : la série ne révèle jamais sa lignée Targaryen.
const MANUAL = new Set(["joffrey-baratheon.yaml", "catelyn-stark.yaml", "selyse-florent.yaml", "jon-snow.yaml", "barristan-selmy.yaml", "brynden-rivers.yaml"]);

// Liens sans référence d'épisode sur le wiki, vérifiés : connus dès la première apparition du personnage
// (familles de naissance et de mariage, Night's Watch des recrues, serviteurs de Daenerys…).
// Les autres restent masqués : Rast chez les Mutineers, Jaqen chez les Faceless Men, Luwin chez les Greyjoy…
// Format "fiche.yaml:groupe".
const KNOWN_AT_INTRO = new Set<string>([
  "alliser-thorne.yaml:night-s-watch",
  "alliser-thorne.yaml:thorne",
  "areo-hotah.yaml:martell",
  "asha-greyjoy.yaml:greyjoy",
  "balon-greyjoy.yaml:greyjoy",
  "benjen-stark.yaml:night-s-watch",
  "benjen-stark.yaml:stark",
  "beric-dondarrion.yaml:baratheon",
  "beric-dondarrion.yaml:dondarrion",
  "daario-naharis.yaml:second-sons",
  "davos-seaworth.yaml:seaworth",
  "dontos-hollard.yaml:baratheon",
  "dontos-hollard.yaml:hollard",
  "doran-martell.yaml:martell",
  "doreah.yaml:targaryen",
  "eddison-tollet.yaml:night-s-watch",
  "eddison-tollet.yaml:tollett",
  "ellaria-sand.yaml:martell",
  "grenn.yaml:night-s-watch",
  "high-septon.yaml:sparrows",
  "hizdahr-zo-loraq.yaml:great-masters",
  "hizdahr-zo-loraq.yaml:loraq",
  "ilyn-payne.yaml:baratheon",
  "ilyn-payne.yaml:payne",
  "irri.yaml:targaryen",
  "janos-slynt.yaml:slynt",
  "jeor-mormont.yaml:mormont",
  "jeor-mormont.yaml:night-s-watch",
  "jeor-mormont.yaml:stark",
  "jojen-reed.yaml:reed",
  "jojen-reed.yaml:stark",
  "joyeuse-erenford.yaml:erenford",
  "joyeuse-erenford.yaml:frey",
  "kevan-lannister.yaml:lannister",
  "lancel-lannister.yaml:lannister",
  "lommy.yaml:night-s-watch",
  "luwin.yaml:order-of-maesters",
  "luwin.yaml:stark",
  "mace-tyrell.yaml:tyrell",
  "mandon-moore.yaml:kingsguard",
  "mandon-moore.yaml:moore",
  "meera-reed.yaml:reed",
  "meera-reed.yaml:stark",
  "meryn-trant.yaml:kingsguard",
  "meryn-trant.yaml:trant",
  "nan.yaml:stark",
  "nymeria-sand.yaml:martell",
  "obara-sand.yaml:martell",
  "olenna-redwyne.yaml:redwyne",
  "petyr-baelish.yaml:baelish",
  "podrick-payne.yaml:lannister",
  "podrick-payne.yaml:payne",
  "polliver.yaml:lannister",
  "pycelle.yaml:baratheon",
  "pycelle.yaml:order-of-maesters",
  "pypar.yaml:night-s-watch",
  "rakharo.yaml:targaryen",
  "rast.yaml:night-s-watch",
  "rickard-karstark.yaml:karstark",
  "rickard-karstark.yaml:stark",
  "rickon-stark.yaml:stark",
  "rodrik-cassel.yaml:cassel",
  "rodrik-cassel.yaml:stark",
  "rorge.yaml:night-s-watch",
  "salladhor-saan.yaml:baratheon",
  "thoros-of-myr.yaml:brotherhood-without-banners",
  "thoros-of-myr.yaml:lord-of-light",
  "timett-son-of-timett.yaml:burned-men",
  "trystane-martell.yaml:martell",
  "tycho-nestoris.yaml:iron-bank-of-braavos",
  "tyene-sand.yaml:martell",
  "unella.yaml:faith-of-the-seven",
  "walda-frey.yaml:bolton",
  "walda-frey.yaml:frey",
  "yohn-royce.yaml:arryn",
  "yohn-royce.yaml:royce",
  "yoren.yaml:night-s-watch",
]);

// Branches qu'on affiche comme une seule famille.
const FAMILY_MERGE: Record<string, string> = { "Baratheon of King's Landing": "Baratheon", "Baratheon of Dragonstone": "Baratheon" };
// Affiliations qui sont des institutions (une fonction, how: office) plutôt que des factions.
const INSTITUTIONS = new Set(["Small Council", "Kingsguard", "Queensguard", "City Watch of King's Landing", "Order of Maesters", "Iron Bank of Braavos"]);
// Allégeance envers une personne : envers sa famille. Les autres personnes sont écartées.
const PERSON_FAMILY: Record<string, string> = { "Sansa Stark": "Stark", "Bran Stark": "Stark" };
// Personnes que le wiki cite comme affiliation, sans fiche chez nous (ou sous un autre nom).
const OTHER_PERSONS = new Set(["Jon Snow", "Brynden Rivers", "Illyrio Mopatis", "Xaro Xhoan Daxos", "Tobho Mott"]);
const characterNames = new Set([...sheets.map((s) => s.name), ...OTHER_PERSONS]);

// Groupes existants : fiches de famille et liste courte de series.yaml.
const families = new Map<string, string>();
for (const f of existsSync(groupsDir) ? readdirSync(groupsDir) : []) {
  const g = parse(readFileSync(join(groupsDir, f), "utf8")) as { id: string; name: string };
  families.set(g.id, g.name);
}
const seriesPath = join(seriesDir, "series.yaml");
const seriesDoc = parseDocument(readFileSync(seriesPath, "utf8"));
const shortGroups = new Map(((seriesDoc.toJS() as { groups?: { id: string; name: unknown; kind: string }[] }).groups ?? []).map((g) => [g.id, g]));

const review: string[] = [];
const family = (name: string) => {
  const label = FAMILY_MERGE[name] ?? name;
  const id = slug(label);
  if (!families.has(id)) {
    families.set(id, label);
    if (!dryRun) writeFileSync(join(groupsDir, `${id}.yaml`), stringify({ id, name: label, kind: "family" }));
    review.push(`new family sheet: ${id}`);
  }
  return id;
};
const other = (name: string) => {
  const id = slug(name);
  if (!shortGroups.has(id)) {
    shortGroups.set(id, { id, name, kind: INSTITUTIONS.has(name) ? "institution" : "faction" });
    review.push(`new group: ${id}`);
  }
  return id;
};

// Un peuple ou une culture (champ Culture) : Dothraki, Northmen, Free Folk.
const people = (name: string) => {
  const id = slug(name);
  if (!shortGroups.has(id)) {
    shortGroups.set(id, { id, name, kind: "people" });
    review.push(`new people: ${id}`);
  }
  return id;
};

for (let i = 0; i < sheets.length; i += 50) {
  const batch = sheets.slice(i, i + 50);
  const texts = await wikitext(batch.map((s) => s.name));
  for (const sheet of batch) {
    const manual = MANUAL.has(sheet.file);
    const text = texts.get(sheet.name);
    if (!text) {
      review.push(`${sheet.file}: no wiki page`);
      continue;
    }
    // Au plus tôt à l'introduction (les codes s01e01 se comparent comme du texte).
    const since = (ref?: string) => (ref && ref > sheet.introduced ? ref : sheet.introduced);
    // Dates de fin déjà présentes dans la fiche (remplies à la main) : on les garde.
    const previous = (parse(sheet.source) as { memberships?: Membership[] }).memberships ?? [];
    const untilOf = (group: string, how?: string) => previous.find((m) => m.group === group && (m.how === "sworn") === (how === "sworn"))?.until;
    const make = (group: string, how: string | undefined, e: Entry): Membership => ({
      group,
      ...(how ? { how } : {}),
      since: since(e.ref),
      // Masqué (until: unknown) quand le lien est passé, ou quand le wiki ne cite aucun épisode : sans date,
      // on ne peut pas savoir quand il est révélé (Rast chez les Mutineers dès sa première apparition).
      // Exception : les liens vérifiés à la main, connus dès la première apparition (KNOWN_AT_INTRO).
      ...((untilOf(group, how) ?? (e.former || (!e.ref && !KNOWN_AT_INTRO.has(`${sheet.file}:${group}`)) ? "unknown" : undefined))
        ? { until: untilOf(group, how) ?? "unknown" }
        : {}),
    });

    // Peuple : visible dès qu'on voit le personnage, même sans référence d'épisode.
    // « Westerosi » n'est pas un peuple au sens de la série : on l'ignore.
    const peopleList: Membership[] = entries(text, "Culture")
      .filter((e) => !/^Westeros/i.test(e.name))
      .map((e) => ({ group: people(e.name), since: since(e.ref), ...(untilOf(slug(e.name)) ? { until: untilOf(slug(e.name))! } : {}) }));
    if (manual) {
      // Fiche corrigée à la main : on n'ajoute que le peuple manquant, sans réécrire le reste (ni ses commentaires).
      const doc = parseDocument(sheet.source);
      const missing = peopleList.filter((m) => !previous.some((p) => p.group === m.group));
      if (missing.length > 0) {
        if (!doc.has("memberships")) doc.set("memberships", []);
        for (const m of missing) doc.addIn(["memberships"], doc.createNode(m));
        if (!dryRun) writeFileSync(join(dir, sheet.file), doc.toString());
      }
      continue;
    }

    const list: Membership[] = [...peopleList];
    for (const e of entries(text, "House")) list.push(make(family(e.name.replace(/^House (of )?/, "")), e.marriage ? "marriage" : "birth", e));
    for (const e of entries(text, "Affiliation")) {
      if (e.name.startsWith("House ")) list.push(make(family(e.name.replace(/^House (of )?/, "")), "sworn", e));
      else if (characterNames.has(e.name) || e.name in PERSON_FAMILY) {
        if (PERSON_FAMILY[e.name]) list.push(make(family(PERSON_FAMILY[e.name]), "sworn", e));
        else review.push(`${sheet.file}: allegiance to a person dropped (${e.name})`);
      } else list.push(make(other(e.name), INSTITUTIONS.has(e.name) ? "office" : undefined, e));
    }
    // Ordre chronologique ; à égalité, le mariage en dernier (c'est lui qui s'affiche).
    // Un même lien peut revenir deux fois (branches fusionnées) : on garde le premier. Une famille de naissance
    // et un serment envers la même famille restent deux liens distincts (Stannis, Baratheon et fidèle à la couronne).
    const key = (m: Membership) => `${m.group}/${m.how === "sworn" ? "sworn" : "member"}`;
    const memberships = list
      .sort((a, b) => a.since.localeCompare(b.since) || Number(a.how === "marriage") - Number(b.how === "marriage"))
      .filter((m, k, all) => all.findIndex((x) => key(x) === key(m)) === k);

    const doc = parseDocument(sheet.source);
    if (memberships.length > 0) doc.set("memberships", memberships);
    else doc.delete("memberships");
    if (!dryRun) writeFileSync(join(dir, sheet.file), doc.toString());
  }
  await sleep(1000);
}

// La liste courte de series.yaml (factions, institutions), triée par nom ; les champs ajoutés à la main sont gardés.
seriesDoc.set(
  "groups",
  [...shortGroups.values()].sort((a, b) => String(a.name).localeCompare(String(b.name))).map((g) => seriesDoc.createNode(g, { flow: true })),
);
if (!dryRun) writeFileSync(seriesPath, seriesDoc.toString({ lineWidth: 0 }));

console.log(`${dryRun ? "[dry run] " : ""}${families.size} families, ${shortGroups.size} other groups`);
if (review.length > 0) console.log(`\nTo review:\n- ${review.join("\n- ")}`);
