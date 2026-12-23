import { parse } from "yaml";
import { episodeId, labelIndex, sections } from "./position.ts";
import { Appearances, type Character, CharacterFile, Group, Series } from "./schema.ts";
import { checkCharacter, checkGroup } from "./validate.ts";

/** `appearances`: character id -> labels of the sections where they are present, in reading order. */
export type LoadedSeries = { series: Series; characters: Character[]; groups: Group[]; appearances: Record<string, string[]> };

/**
 * Analyse et valide toutes les séries à partir d'un dictionnaire { chemin: texte YAML }.
 * Indépendant de Vite : utilisable dans le navigateur, dans Node (script de build) et dans les tests.
 * Lance une erreur qui liste tous les problèmes trouvés.
 */
export function validateAll(files: Record<string, string>): LoadedSeries[] {
  const problems: string[] = [];
  const result: LoadedSeries[] = [];

  // Triés pour obtenir le même ordre dans Node et dans Vite.
  const seriesFiles = Object.keys(files)
    .filter((path) => path.endsWith("/series.yaml"))
    .sort();
  for (const seriesPath of seriesFiles) {
    const folder = seriesPath.slice(0, -"series.yaml".length);
    const parsedSeries = Series.safeParse(parse(files[seriesPath]));
    if (!parsedSeries.success) {
      problems.push(`${seriesPath}: ${parsedSeries.error.message}`);
      continue;
    }
    const series = parsedSeries.data;

    // Fiches de groupe : elles s'ajoutent à la liste courte de series.yaml (id, nom, sorte, couleur).
    const groups: Group[] = [];
    const groupPaths = new Map<string, string>();
    for (const path of Object.keys(files)
      .filter((p) => p.startsWith(`${folder}groups/`))
      .sort()) {
      const parsed = Group.safeParse(parse(files[path]));
      if (!parsed.success) {
        problems.push(`${path}: ${parsed.error.message}`);
        continue;
      }
      const group = parsed.data;
      if (series.groups.some((g) => g.id === group.id)) problems.push(`${path}: duplicate group id "${group.id}" (also in series.yaml or another sheet)`);
      series.groups.push({ id: group.id, name: group.name, kind: group.kind, ...(group.hex ? { hex: group.hex } : {}) });
      groupPaths.set(group.id, path);
      groups.push(group);
    }
    for (const group of groups) problems.push(...checkGroup(series, group).map((p) => `${groupPaths.get(group.id)}: ${p}`));

    // Présences : un fichier par tome (clés : sections) ou par saison (clés : épisodes, s01e01),
    // lu avant les fiches puisqu'il peut fournir `introduced`.
    const appearances: Record<string, string[]> = {};
    const appearancePaths = new Map<string, string>();
    for (const path of Object.keys(files)
      .filter((p) => p.startsWith(`${folder}appearances/`))
      .sort()) {
      const bookId = path.slice(path.lastIndexOf("/") + 1, -".yaml".length);
      const book = series.books.find((b) => b.id === bookId);
      if (!book) {
        problems.push(`${path}: appearances need a book or season of the series, named after its id (e.g. rr.yaml, s01.yaml)`);
        continue;
      }
      const parsed = Appearances.safeParse(parse(files[path]) ?? {});
      if (!parsed.success) {
        problems.push(`${path}: ${parsed.error.message}`);
        continue;
      }
      const tv = series.medium === "tv";
      const known = tv ? Array.from({ length: book.episodes ?? 0 }, (_, i) => episodeId(book.id, i + 1)) : sections(book);
      for (const [section, ids] of Object.entries(parsed.data)) {
        if (!known.includes(section)) {
          problems.push(`${path}: unknown ${tv ? "episode" : "section"} "${section}" in ${tv ? "season" : "book"} "${bookId}"`);
          continue;
        }
        const seen = new Set<string>();
        for (const id of ids) {
          if (seen.has(id)) problems.push(`${path}: "${id}" listed twice in "${section}"`);
          seen.add(id);
          // Un épisode (s01e01) est déjà une position ; une section se préfixe de son tome (rr:c1).
          (appearances[id] ??= []).push(tv ? section : `${bookId}:${section}`);
          appearancePaths.set(id, path);
        }
      }
    }
    for (const labels of Object.values(appearances)) labels.sort((a, b) => labelIndex(series, a) - labelIndex(series, b));

    const characters: Character[] = [];
    const paths = new Map<string, string>();
    for (const path of Object.keys(files).filter((p) => p.startsWith(`${folder}characters/`))) {
      const parsed = CharacterFile.safeParse(parse(files[path]));
      if (!parsed.success) {
        problems.push(`${path}: ${parsed.error.message}`);
        continue;
      }
      const file = parsed.data;
      if (paths.has(file.id)) problems.push(`${path}: duplicate id "${file.id}" (also in ${paths.get(file.id)})`);
      paths.set(file.id, path);
      // `introduced` est déduit de la première présence quand la fiche ne le donne pas.
      const first = appearances[file.id]?.[0];
      const introduced = file.introduced ?? first;
      if (introduced === undefined) {
        problems.push(`${path}: needs "introduced", or appearances in data/${series.id}/appearances/`);
        continue;
      }
      if (first !== undefined && file.introduced !== undefined) {
        try {
          if (labelIndex(series, first) < labelIndex(series, file.introduced)) {
            problems.push(`${path}: present in "${first}", before "introduced" (${file.introduced}); remove "introduced" to deduce it`);
          }
        } catch {
          // Position inconnue : signalée par checkCharacter.
        }
      }
      characters.push({ ...file, introduced });
    }
    for (const [id, path] of appearancePaths) {
      if (!paths.has(id)) problems.push(`${path}: unknown character "${id}"`);
    }
    // Vérifié une fois tout le monde chargé, puisque les relations pointent vers d'autres personnages.
    for (const character of characters) {
      problems.push(...checkCharacter(series, character, characters).map((p) => `${paths.get(character.id)}: ${p}`));
    }
    result.push({ series, characters, groups, appearances });
  }

  if (problems.length > 0) throw new Error(`Invalid data:\n- ${problems.join("\n- ")}`);
  return result;
}
