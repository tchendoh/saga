// Valide les YAML de /data et écrit le résultat en JSON, prêt pour le site (et plus tard l'app native).
// Lancé par Node directement, sans compilation : npm run data
import { mkdirSync, readdirSync, readFileSync, writeFileSync } from "node:fs";
import { join, relative } from "node:path";
import { validateAll } from "../src/model/validateAll.ts";

// data/ est à la racine du dépôt, commun à tous les projets ; le JSON est écrit dans web/.
const repoRoot = join(import.meta.dirname, "../..");
const webRoot = join(import.meta.dirname, "..");
const outputFile = join(webRoot, "src/generated/data.json");

// Clés relatives à la racine du dépôt, comme dans load.ts : "/data/red-rising/series.yaml"
const files: Record<string, string> = {};
for (const entry of readdirSync(join(repoRoot, "data"), { recursive: true, withFileTypes: true })) {
  if (!entry.isFile() || !entry.name.endsWith(".yaml")) continue;
  const fullPath = join(entry.parentPath, entry.name);
  files[`/${relative(repoRoot, fullPath)}`] = readFileSync(fullPath, "utf8");
}

try {
  const all = validateAll(files);
  mkdirSync(join(webRoot, "src/generated"), { recursive: true });
  writeFileSync(outputFile, `${JSON.stringify(all)}\n`);
  const count = all.reduce((sum, s) => sum + s.characters.length, 0);
  console.log(`data: ${all.length} series, ${count} characters -> ${relative(webRoot, outputFile)}`);
} catch (error) {
  console.error(error instanceof Error ? error.message : error);
  process.exit(1);
}
