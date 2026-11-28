import { parse } from "yaml";
import { Character, House, Series } from "./schema.ts";
import { checkCharacter, checkHouse } from "./validate.ts";

export type LoadedSeries = { series: Series; characters: Character[]; houses: House[] };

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

    // Fiches de maison : elles s'ajoutent à la liste courte de series.yaml (id, nom, couleur).
    const houses: House[] = [];
    const housePaths = new Map<string, string>();
    for (const path of Object.keys(files)
      .filter((p) => p.startsWith(`${folder}houses/`))
      .sort()) {
      const parsed = House.safeParse(parse(files[path]));
      if (!parsed.success) {
        problems.push(`${path}: ${parsed.error.message}`);
        continue;
      }
      const house = parsed.data;
      if (series.houses.some((h) => h.id === house.id)) problems.push(`${path}: duplicate house id "${house.id}" (also in series.yaml or another sheet)`);
      series.houses.push({ id: house.id, name: house.name, ...(house.hex ? { hex: house.hex } : {}) });
      housePaths.set(house.id, path);
      houses.push(house);
    }
    for (const house of houses) problems.push(...checkHouse(series, house).map((p) => `${housePaths.get(house.id)}: ${p}`));

    const characters: Character[] = [];
    const paths = new Map<string, string>();
    for (const path of Object.keys(files).filter((p) => p.startsWith(`${folder}characters/`))) {
      const parsed = Character.safeParse(parse(files[path]));
      if (!parsed.success) {
        problems.push(`${path}: ${parsed.error.message}`);
        continue;
      }
      if (paths.has(parsed.data.id)) problems.push(`${path}: duplicate id "${parsed.data.id}" (also in ${paths.get(parsed.data.id)})`);
      paths.set(parsed.data.id, path);
      characters.push(parsed.data);
    }
    // Vérifié une fois tout le monde chargé, puisque les relations pointent vers d'autres personnages.
    for (const character of characters) {
      problems.push(...checkCharacter(series, character, characters).map((p) => `${paths.get(character.id)}: ${p}`));
    }
    result.push({ series, characters, houses });
  }

  if (problems.length > 0) throw new Error(`Invalid data:\n- ${problems.join("\n- ")}`);
  return result;
}
