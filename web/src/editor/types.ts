// Types partagés entre la page /edit (navigateur) et le serveur d'édition (scripts/editor.ts).

/** Une chose à écrire dans nos propres mots. */
export type QueueItem = {
  /** Identifiant stable, pour l'enregistrement. */
  id: string;
  kind: "draft" | "death" | "description" | "words";
  seriesId: string;
  seriesTitle: string;
  /** Chemin du fichier YAML, relatif à la racine du projet. */
  file: string;
  /** Personnage ou groupe concerné, tel qu'affiché. */
  subject: string;
  /** Unité où l'information devient visible (rr, s01e09…). */
  since: string;
  /** Position dans la liste des faits (brouillons). */
  index?: number;
  /** Texte actuel, à reformuler. */
  fr?: string;
  en?: string;
  /** Indices tirés des commentaires de la fiche (épisode de la mort, interprète, alias…). */
  hints: string[];
};

export type SaveRequest = { id: string; fr: string; en: string };
export type SaveResponse = { ok: true; note?: string } | { ok: false; error: string };
