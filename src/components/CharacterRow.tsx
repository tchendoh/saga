import { useEffect, useState, type CSSProperties } from "react";
import { createPortal } from "react-dom";
import type { STRINGS } from "../i18n";
import { facePosition, GROUP_ROLES, nameParts, type CharacterView } from "../model/view";
import { SwipeRow } from "./SwipeRow";

type Props = {
  view: CharacterView;
  t: (typeof STRINGS)["fr"];
  favorite: boolean;
  known: boolean;
  isNew: boolean;
  onToggleFavorite: () => void;
  onToggleKnown: () => void;
  onAcknowledge: () => void;
  newInBook: boolean;
  highlighted: boolean;
  onGoTo: (id: string) => void;
  onOpenGroup: (id: string) => void;
  /** Ouvre la fiche complète sans clic (une recherche qui ne trouve que ce personnage). */
  autoExpand: boolean;
};

export function CharacterRow(props: Props) {
  const { view, t, favorite, known, isNew, onToggleFavorite, onToggleKnown, onAcknowledge } = props;
  const [showPrevious, setShowPrevious] = useState(false);
  // Fiche courte par défaut ; un clic l'allonge. Sans choix du lecteur (null), on suit autoExpand.
  const [open, setOpen] = useState<boolean | null>(null);
  const expanded = open ?? props.autoExpand;
  const toggle = () => setOpen(!expanded);
  // Photo agrandie par-dessus la page ; un clic n'importe où la referme.
  const [zoomed, setZoomed] = useState(false);
  // Rapport largeur / hauteur de l'écran, suivi pendant l'agrandissement (on peut tourner le téléphone).
  const [screenRatio, setScreenRatio] = useState(1);
  useEffect(() => {
    if (!zoomed) return;
    const update = () => setScreenRatio(innerWidth / innerHeight);
    update();
    addEventListener("resize", update);
    return () => removeEventListener("resize", update);
  }, [zoomed]);
  // Une ligne par groupe actuel, famille comprise, même si le nom la contient déjà.
  const lines = GROUP_ROLES.filter((role) => view.groups[role]);
  // Dans le titre, le nom de famille (« Stark » dans « Arya Stark ») mène aussi à la page de la famille.
  const family = view.groups.family;
  const familyWord = family?.name.split(/ of | de /)[0].toLowerCase();
  // Couleur de la fiche : la caste (Red Rising), sinon la famille (Game of Thrones), sinon neutre.
  const tint = view.color?.hex ?? view.familyHex;
  const color = (tint ? { "--c": tint } : {}) as CSSProperties;

  const name = (
    <h2 className="name">
      {/* Découpé mot à mot, pour styliser la particule et rendre le nom de famille cliquable. */}
      {nameParts(view.name, view.color?.particle)
        .flatMap((part) => (part.isParticle ? [part] : part.text.split(/(\s+)/).map((text) => ({ text, isParticle: false }))))
        .map((part, i) =>
          part.isParticle ? (
            <span key={i} className="particle">
              {part.text}
            </span>
          ) : family && part.text.toLowerCase() === familyWord ? (
            <button key={i} className="link name-link" onClick={(e) => (e.stopPropagation(), props.onOpenGroup(family.id))}>
              {part.text}
            </button>
          ) : (
            part.text
          ),
        )}
    </h2>
  );

  const hasFooterTags = isNew || props.newInBook || view.roles.length > 0 || view.death !== undefined;

  return (
    <SwipeRow
      className="card-swipe"
      style={color}
      actions={[
        { label: known ? t.unmarkKnownShort : t.markKnownShort, icon: "✓", onAction: onToggleKnown, tone: "accent" },
        { label: favorite ? t.unfavorite : t.favorite, icon: favorite ? "☆" : "★", onAction: onToggleFavorite },
      ]}
    >
      <article
        id={`char-${view.id}`}
        className={`card${expanded ? "" : " short"}${favorite ? " pinned" : ""}${props.highlighted ? " highlight" : ""}`}
        onClick={(e) => {
          // Un clic sur un bouton ou un lien garde son propre effet ; une sélection de texte n'allonge rien.
          if ((e.target as HTMLElement).closest("button, a") || getSelection()?.toString()) return;
          toggle();
        }}
      >
        {/* Header: identity on the left; color (and, with a mouse, actions) in the top-right corner */}
        <header className="card-head">
          {/* Portrait carré, recadré sur le visage (voir facePosition). */}
          {view.portrait && (
            <button className="portrait-btn" onClick={(e) => (e.stopPropagation(), setZoomed(true))} aria-label={view.name}>
              <img className="portrait" src={view.portrait.src} alt="" loading="lazy" style={{ objectPosition: view.portrait.position }} />
            </button>
          )}
          {/* Rendu dans <body> : la fiche glissante est transformée, ce qui piégerait un position: fixed. */}
          {zoomed &&
            view.portrait &&
            createPortal(
              // La couleur de la fiche (--c) est reprise ici, puisque le portail sort de la fiche.
              <div className="portrait-zoom" style={color} role="dialog" aria-label={view.name} onClick={() => setZoomed(false)}>
                {/* --face : le cadrage plein écran (téléphone à l'horizontale), centré sur le visage. */}
                <img
                  src={view.portrait.src}
                  alt={view.name}
                  style={{ "--ratio": view.portrait.ratio, "--face": facePosition(view.portrait, screenRatio) } as CSSProperties}
                />
              </div>,
              document.body,
            )}
          <div className="card-id">
            {name}
            {view.aliases.length > 0 && (
              <div className="aliases">{view.aliases.map((a) => `« ${a} »`).join("  ")}</div>
            )}
          </div>
          {view.color && <span className="tag caste">{view.color.name}</span>}
          {/* Pour le clavier et les lecteurs d'écran : le même effet que le clic sur la fiche. */}
          <button className="visually-hidden" aria-expanded={expanded} onClick={toggle}>
            {expanded ? t.collapseCard : t.expandCard}
          </button>
          <span className="actions">
            <button className={`act${favorite ? " on" : ""}`} onClick={onToggleFavorite} aria-pressed={favorite} aria-label={favorite ? t.unfavorite : t.favorite} title={favorite ? t.unfavorite : t.favorite}>
              {favorite ? "★" : "☆"}
            </button>
            <button className={`act${known ? " on" : ""}`} onClick={onToggleKnown} aria-pressed={known} aria-label={known ? t.unmarkKnown : t.markKnown} title={known ? t.unmarkKnown : t.markKnown}>
              ✓
            </button>
          </span>
        </header>

        {/* Fiche courte : la première description, sur une ligne. */}
        {!expanded && view.facts.length > 0 && (
          <div className="card-body">
            <p className="desc clamp">{view.facts[0]}</p>
          </div>
        )}
        {expanded && (view.facts.length > 0 || view.death) && (
          <div className="card-body">
            {view.facts.map((fact) => (
              <p key={fact} className="desc">
                {fact}
              </p>
            ))}
            {view.death && <p className="desc death">{view.death}</p>}
          </div>
        )}

        {/* Details: fixed fields, each shown only when it has a value */}
        {expanded && (view.title || lines.length > 0 || view.formerGroups.length > 0 || view.relations.length > 0 || view.homonyms) && (
        <dl className="card-details">
          {/* Une ligne par sorte de groupe : famille, maison d'école, allégeance, fonction, caste. */}
          {lines.map((role) => (
            <div key={role}>
              <dt>{t.groupRoles[role]}</dt>
              <dd>
                {/* Le nom du groupe mène à sa page (membres, devise, siège…). */}
                <button className="link" onClick={() => props.onOpenGroup(view.groups[role]!.id)}>
                  {view.groups[role]!.name}
                </button>
              </dd>
            </div>
          ))}
          {view.title && (
            <div>
              <dt>{t.title}</dt>
              <dd>{view.title}</dd>
            </div>
          )}
          {view.formerGroups.length > 0 && (
            <div>
              <dt>{t.formerGroups}</dt>
              <dd>{view.formerGroups.map((g) => (g.sworn ? `${g.name} (${t.groupRoles.allegiance.toLowerCase()})` : g.name)).join(", ")}</dd>
            </div>
          )}
          {view.relations.map((relation) => (
            <div key={`${relation.type}-${relation.targetId}`}>
              <dt>{t.relation(relation.type, relation.targetGender)}</dt>
              <dd>
                <button className="link" onClick={() => props.onGoTo(relation.targetId)}>
                  {relation.targetName}
                </button>
              </dd>
            </div>
          ))}
          {view.homonyms && (
            <div>
              <dt>{t.notToConfuse}</dt>
              <dd>
                {view.homonyms.map((other, i) => (
                  <span key={other.id}>
                    {i > 0 && ", "}
                    <button className="link" onClick={() => props.onGoTo(other.id)}>
                      {other.name}
                    </button>
                  </span>
                ))}
              </dd>
            </div>
          )}
        </dl>
        )}

        {/* Footer: status tags and former names */}
        <footer className="card-foot">
          {hasFooterTags && (
            <span className="tags">
              {props.newInBook && <span className="tag fresh">{t.newInBook}</span>}
              {isNew && (
                <button className="tag new" onClick={onAcknowledge} title={t.acknowledge}>
                  {t.newInfo}
                </button>
              )}
              {view.roles.map((role) => (
                <span key={role} className="tag role">
                  {t.roles[role]}
                </span>
              ))}
              {view.death && <span className="tag dead">† {t.dead}</span>}
            </span>
          )}
          {expanded && view.previousNames.length > 0 && (
            <span className="previous">
              <button onClick={() => setShowPrevious(!showPrevious)} aria-expanded={showPrevious}>
                {showPrevious ? t.hidePreviousNames : t.previousNames(view.previousNames.length)}
              </button>
              {showPrevious && <span> {view.previousNames.join(", ")}</span>}
            </span>
          )}
        </footer>
      </article>
    </SwipeRow>
  );
}
