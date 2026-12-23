import { useEffect, useState } from "react";
import type { QueueItem, SaveResponse } from "../editor/types";

// Page d'édition (/edit), en développement seulement : une file de textes à écrire dans nos propres mots.
// Pas de traduction de l'interface : c'est un outil d'auteur.

const KINDS: Record<QueueItem["kind"], string> = {
  draft: "Brouillons à réécrire",
  death: "Morts à décrire",
  description: "Descriptions manquantes",
  words: "Devises à traduire",
};

export function EditPage() {
  const [queue, setQueue] = useState<QueueItem[] | null>(null);
  const [series, setSeries] = useState("");
  const [kind, setKind] = useState<QueueItem["kind"] | "">("");
  const [skipped, setSkipped] = useState<string[]>([]);
  // Message du dernier enregistrement. Une erreur ne concerne que l'élément qui l'a causée (itemId).
  const [message, setMessage] = useState<{ error: boolean; text: string; itemId?: string } | null>(null);
  const [saving, setSaving] = useState(false);

  const load = () =>
    fetch("/api/edit/queue")
      .then((r) => r.json() as Promise<QueueItem[]>)
      .then(setQueue);
  useEffect(() => {
    void load();
  }, []);

  const filtered = (queue ?? []).filter((i) => (!series || i.seriesId === series) && (!kind || i.kind === kind));
  const item = filtered.find((i) => !skipped.includes(i.id));

  const save = async (item: QueueItem, fr: string, en: string) => {
    setSaving(true);
    const response = await fetch("/api/edit/save", { method: "POST", headers: { "Content-Type": "application/json" }, body: JSON.stringify({ id: item.id, fr, en }) });
    const result = (await response.json()) as SaveResponse;
    setSaving(false);
    if (result.ok) {
      setMessage({ error: false, text: `${result.note ?? "Enregistré."} (${item.file})` });
      await load();
    } else setMessage({ error: true, text: result.error, itemId: item.id });
  };

  if (!queue) return <p className="help">Chargement…</p>;
  const seriesList = [...new Map(queue.map((i) => [i.seriesId, i.seriesTitle])).entries()];
  const remaining = filtered.filter((i) => !skipped.includes(i.id)).length;

  return (
    <div className="settings edit-page">
      <div className="topbar">
        <a className="iconbtn" href="/">
          ‹ Saga
        </a>
      </div>
      <h1>Édition</h1>
      <p className="help">Les textes sont écrits directement dans les fiches YAML, après validation. Relisez avec git avant de commiter.</p>

      <div className="row2">
        <label className="book">
          <span className="visually-hidden">Série</span>
          <select value={series} onChange={(e) => (setSeries(e.target.value), setMessage(null))}>
            <option value="">Toutes les séries</option>
            {seriesList.map(([id, title]) => (
              <option key={id} value={id}>
                {title}
              </option>
            ))}
          </select>
        </label>
        <label className="book">
          <span className="visually-hidden">Sorte</span>
          <select value={kind} onChange={(e) => (setKind(e.target.value as QueueItem["kind"] | ""), setMessage(null))}>
            <option value="">Tout</option>
            {(Object.keys(KINDS) as QueueItem["kind"][]).map((k) => (
              <option key={k} value={k}>
                {KINDS[k]} ({(queue ?? []).filter((i) => i.kind === k && (!series || i.seriesId === series)).length})
              </option>
            ))}
          </select>
        </label>
        <span className="count">{remaining} à faire</span>
      </div>


      {!item ? (
        <p className="help">Rien à faire ici. {skipped.length > 0 && <button className="link" onClick={() => setSkipped([])}>Revoir les éléments passés</button>}</p>
      ) : (
        // La clé recrée l'éditeur à chaque élément : ses champs repartent du texte actuel.
        <ItemEditor key={item.id} item={item} saving={saving} onSave={(fr, en) => void save(item, fr, en)} onSkip={() => (setSkipped([...skipped, item.id]), setMessage(null))} />
      )}
      {/* Le message suit l'éditeur, là où l'on vient de cliquer. */}
      {message && (!message.error || message.itemId === item?.id) && <p className={message.error ? "banner" : "help"}>{message.text}</p>}
    </div>
  );
}

type EditorProps = { item: QueueItem; saving: boolean; onSave: (fr: string, en: string) => void; onSkip: () => void };

/** Un élément de la file : contexte, indices et les deux textes, préremplis avec le texte actuel. */
function ItemEditor({ item, saving, onSave, onSkip }: EditorProps) {
  const [fr, setFr] = useState(item.fr ?? "");
  const [en, setEn] = useState(item.en ?? "");
  return (
    <section className="setting">
      <p className="eyebrow">
        {KINDS[item.kind]} · {item.seriesTitle} · {item.since.toUpperCase()}
      </p>
      <h2>{item.subject}</h2>
      <p className="help">
        <code>{item.file}</code>
      </p>
      {item.hints.length > 0 && (
        <ul className="hints">
          {item.hints.map((hint) => (
            <li key={hint}>{hint}</li>
          ))}
        </ul>
      )}
      <label className="field">
        <span>Français</span>
        <textarea value={fr} onChange={(e) => setFr(e.target.value)} rows={3} lang="fr" />
      </label>
      <label className="field">
        <span>English</span>
        <textarea value={en} onChange={(e) => setEn(e.target.value)} rows={3} lang="en" />
      </label>
      <div className="row2">
        {/* Jamais désactivé en silence : le serveur explique ce qui manque. */}
        <button className="chip" onClick={() => onSave(fr, en)} disabled={saving}>
          {saving ? "Enregistrement…" : "Enregistrer"}
        </button>
        <button className="chip" onClick={onSkip}>
          Passer
        </button>
      </div>
    </section>
  );
}
