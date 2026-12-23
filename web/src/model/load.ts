import { validateAll, type LoadedSeries } from "./validateAll.ts";

export type { LoadedSeries };

// data/ est à la racine du dépôt, hors de la racine de Vite (web/) : le glob est donc relatif à ce fichier.
const modules = import.meta.glob("../../../data/*/**/*.yaml", { query: "?raw", import: "default", eager: true }) as Record<string, string>;

// "../../../data/red-rising/series.yaml" -> "/data/red-rising/series.yaml", la forme attendue par validateAll.
const files = Object.fromEntries(Object.entries(modules).map(([path, source]) => [path.replace(/^(\.\.\/)+/, "/"), source]));

/** Parses and validates every series under /data. Throws with every problem found. */
export function loadAll(): LoadedSeries[] {
  return validateAll(files);
}
