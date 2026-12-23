// Serveur d'édition, pour la page /edit : seulement avec `npm run dev`, jamais sur le site publié.
//
// GET  /api/edit/queue : la file des choses à écrire dans nos propres mots (brouillons, morts,
//                        descriptions manquantes, devises sans français).
// POST /api/edit/save  : enregistre un texte { id, fr, en } dans la fiche YAML. Toutes les données
//                        sont revalidées avant l'écriture : en cas d'erreur, rien n'est écrit.
// Après un enregistrement, src/generated/data.json est régénéré : le site se met à jour tout seul.
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import type { IncomingMessage, ServerResponse } from "node:http";
import { join, relative } from "node:path";
import { parse, parseDocument } from "yaml";
import type { Plugin } from "vite";
import type { QueueItem, SaveRequest, SaveResponse } from "../src/editor/types.ts";
import { validateAll } from "../src/model/validateAll.ts";

// data/ est à la racine du dépôt, commun à tous les projets ; le JSON est écrit dans web/.
const repoRoot = join(import.meta.dirname, "../..");
const webRoot = join(import.meta.dirname, "..");

/** Tous les YAML de /data, avec les mêmes clés que load.ts ("/data/red-rising/series.yaml"). */
function readData(): Record<string, string> {
  const files: Record<string, string> = {};
  for (const entry of readdirSync(join(repoRoot, "data"), { recursive: true, withFileTypes: true })) {
    if (!entry.isFile() || !entry.name.endsWith(".yaml")) continue;
    const full = join(entry.parentPath, entry.name);
    files[`/${relative(repoRoot, full)}`] = readFileSync(full, "utf8");
  }
  return files;
}

type Text = string | { en: string; fr: string };
const english = (text: Text) => (typeof text === "string" ? text : text.en);
/** Les commentaires d'une fiche, sans le « # » : indices utiles pour écrire (épisode, interprète, alias…). */
const comments = (source: string) =>
  source
    .split("\n")
    .filter((line) => line.trimStart().startsWith("#"))
    .map((line) => line.trim().replace(/^#\s?/, ""))
    .filter(Boolean);

export function buildQueue(files: Record<string, string>): QueueItem[] {
  const items: QueueItem[] = [];
  for (const seriesPath of Object.keys(files)
    .filter((p) => p.endsWith("/series.yaml"))
    .sort()) {
    const folder = seriesPath.slice(0, -"series.yaml".length);
    const series = parse(files[seriesPath]) as { id: string; title: Text };
    const base = { seriesId: series.id, seriesTitle: english(series.title) };
    const inFolder = (sub: string) =>
      Object.keys(files)
        .filter((p) => p.startsWith(`${folder}${sub}/`))
        .sort();

    const descriptions: (QueueItem & { weight: number })[] = [];
    for (const path of inFolder("characters")) {
      const source = files[path];
      const c = parse(source) as {
        id: string;
        introduced: string;
        names: { value: Text }[];
        facts?: { since: string; draft?: boolean; value: { fr?: string; en?: string } }[];
        death?: unknown;
      };
      const subject = english(c.names.at(-1)!.value);
      const file = path.slice(1);
      const hints = comments(source);
      // Brouillons à réécrire, en français et en anglais.
      (c.facts ?? []).forEach((fact, index) => {
        if (fact.draft) items.push({ ...base, id: `draft:${file}:${index}`, kind: "draft", file, subject, since: fact.since, index, fr: fact.value.fr, en: fact.value.en, hints });
      });
      // Morts dont l'épisode est connu (commentaire « death: s01e09 Baelor ») mais pas encore décrites.
      const death = hints.find((h) => h.startsWith("death: "));
      if (death && !c.death) items.push({ ...base, id: `death:${file}`, kind: "death", file, subject, since: death.split(" ")[1], hints });
      // Personnages sans aucune description ; les plus présents d'abord (nombre de saisons d'après le wiki).
      if ((c.facts ?? []).length === 0) {
        const seasons = hints.find((h) => h.startsWith("wiki seasons: "))?.split(",").length ?? 0;
        descriptions.push({ ...base, id: `description:${file}`, kind: "description", file, subject, since: c.introduced, hints, weight: seasons });
      }
    }
    // Devises sans version française.
    for (const path of inFolder("groups")) {
      const g = parse(files[path]) as { name: Text; words?: { since: string; value: Text }[] };
      const words = g.words?.[0];
      if (words && typeof words.value === "string")
        items.push({ ...base, id: `words:${path.slice(1)}`, kind: "words", file: path.slice(1), subject: english(g.name), since: words.since, en: words.value, hints: [] });
    }
    items.push(...descriptions.sort((a, b) => b.weight - a.weight || a.subject.localeCompare(b.subject)).map(({ weight: _weight, ...item }) => item));
  }
  return items;
}

/** Applique un texte à la fiche ; renvoie le nouveau contenu du fichier. */
export function applyText(source: string, item: QueueItem, fr: string, en: string): string {
  const doc = parseDocument(source);
  // Seulement les langues écrites ; il en manque une, le fait reste (ou devient) un brouillon.
  const value = { ...(fr ? { fr } : {}), ...(en ? { en } : {}) };
  const complete = Boolean(fr && en);
  switch (item.kind) {
    case "draft":
      doc.setIn(["facts", item.index!, "value"], value);
      if (complete) doc.deleteIn(["facts", item.index!, "draft"]);
      break;
    case "death":
      doc.set("death", { since: item.since, value });
      break;
    case "description": {
      const facts = (doc.toJS() as { facts?: unknown[] }).facts ?? [];
      doc.set("facts", [...facts, { since: item.since, ...(complete ? {} : { draft: true }), value }]);
      break;
    }
    case "words":
      doc.setIn(["words", 0, "value"], doc.createNode({ en, fr }, { flow: true }));
      break;
  }
  return doc.toString();
}

function save(request: SaveRequest): SaveResponse {
  const fr = request.fr.trim();
  const en = request.en.trim();
  const files = readData();
  const item = buildQueue(files).find((i) => i.id === request.id);
  if (!item) return { ok: false, error: "Cet élément n'est plus dans la file (déjà enregistré ?)." };
  if (!fr && !en) return { ok: false, error: "Écrivez au moins un texte, en français ou en anglais." };
  // Une description ou un brouillon peut n'avoir qu'une langue : il reste alors un brouillon, dans la file.
  // Une mort ou une devise demande les deux langues (le format n'a pas de brouillon pour elles).
  if ((!fr || !en) && (item.kind === "death" || item.kind === "words"))
    return { ok: false, error: `Il manque le texte ${fr ? "anglais" : "français"} : une ${item.kind === "death" ? "mort" : "devise"} demande les deux langues.` };
  const key = `/${item.file}`;
  const updated = { ...files, [key]: applyText(files[key], item, fr, en) };
  let all;
  try {
    // La même validation qu'au build : une erreur empêche l'écriture.
    all = validateAll(updated);
  } catch (error) {
    return { ok: false, error: error instanceof Error ? error.message : String(error) };
  }
  writeFileSync(join(repoRoot, item.file), updated[key]);
  if (!fr || !en) return { ok: true, note: `Enregistré comme brouillon : il manque le texte ${fr ? "anglais" : "français"}.` };
  mkdirSync(join(webRoot, "src/generated"), { recursive: true });
  writeFileSync(join(webRoot, "src/generated/data.json"), `${JSON.stringify(all)}\n`);
  return { ok: true };
}

const send = (res: ServerResponse, status: number, body: unknown) => {
  res.statusCode = status;
  res.setHeader("Content-Type", "application/json");
  res.end(JSON.stringify(body));
};
const readBody = (req: IncomingMessage) =>
  new Promise<string>((resolve) => {
    let body = "";
    req.on("data", (chunk) => (body += chunk));
    req.on("end", () => resolve(body));
  });

/** Extension Vite : n'existe qu'en développement (apply: "serve"). */
export function editorPlugin(): Plugin {
  return {
    name: "saga-editor",
    apply: "serve",
    configureServer(server) {
      server.middlewares.use("/api/edit", (req, res) => {
        void (async () => {
          try {
            if (req.method === "GET" && req.url === "/queue") return send(res, 200, buildQueue(readData()));
            if (req.method === "POST" && req.url === "/save") {
              const result = save(JSON.parse(await readBody(req)) as SaveRequest);
              return send(res, result.ok ? 200 : 400, result);
            }
            send(res, 404, { ok: false, error: "Not found" });
          } catch (error) {
            send(res, 500, { ok: false, error: error instanceof Error ? error.message : String(error) });
          }
        })();
      });
    },
  };
}
