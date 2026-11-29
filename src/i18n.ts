import type { SpoilerLevel } from "./model/position";
import type { Edition, Gender, Language, RelationType, Role, Series } from "./model/schema";
import type { GroupBy, GroupRole } from "./model/view";

type Gendered = { f: string; m: string; any: string };
const pick = (labels: Gendered, gender?: Gender) => (gender ? labels[gender] : labels.any);

const fr = {
  tagline: (book: number, title: string) => `Tome ${book}, ${title} : seulement ce que vous savez déjà.`,
  searchPlaceholder: "Nom, surnom…",
  searchLabel: "Rechercher un personnage",
  clearSearch: "Effacer la recherche",
  currentBook: "Tome en cours",
  lastWatched: "Dernier épisode vu",
  currentChapter: "Chapitre en cours",
  /** Section d'un tome : « p », « e », « c12 » ou une section d'ouverture (« sovereign »). */
  section: (id: string) =>
    id === "p" ? "Prologue" : id === "e" ? "Épilogue" : /^c\d+$/.test(id) ? `Chapitre ${id.slice(1)}` : id.charAt(0).toUpperCase() + id.slice(1),
  episode: (n: number) => `Épisode ${n}`,
  series: "Série",
  spoilerLevel: "Divulgâcheurs",
  spoilerHelp: "Ce que Saga vous montre du tome choisi. Ce réglage vaut pour cette série seulement.",
  spoilers: { none: "Rien", finished: "Tome fini", all: "Tout" } as Record<SpoilerLevel, string>,
  allBanner: "Divulgâcheurs : « Tout ». Toute la série est dévoilée.",
  noResults: "Aucun personnage ne correspond. Essayez un surnom.",
  roles: { protagonist: "Protagoniste", narrator: "Narrateur" } as Record<Role, string>,
  dead: "Mort",
  previousNames: (n: number) => `Anciens noms (${n})`,
  hidePreviousNames: "Masquer les anciens noms",
  expandCard: "Afficher toute la fiche",
  collapseCard: "Réduire la fiche",
  settings: "Réglages",
  back: "Retour",
  language: "Langue de l'application",
  languageHelp: "Menus et descriptions des personnages.",
  edition: "Édition lue",
  editionHelp: "Noms, surnoms, titres et termes de l'univers, tels qu'ils apparaissent dans votre livre.",
  languages: { fr: "Français", en: "English" } as Record<Language, string>,
  editions: { en: "Anglaise (originale)", fr: "Française" } as Record<Edition, string>,
  storageNote: "Vos réglages sont enregistrés seulement dans ce navigateur.",
  reset: "Réinitialiser les réglages",
  /** Libellé de chaque ligne de groupe dans la fiche. */
  groupRoles: { family: "Famille", people: "Peuple", schoolHouse: "Maison", side: "Camp", allegiance: "Allégeance", office: "Fonction", caste: "Caste" } as Record<GroupRole, string>,
  formerGroups: "Anciennement",
  groupWords: "Devise",
  groupSeat: "Siège",
  groupRegion: "Région",
  groupMembers: "Membres",
  groupByMarriage: "Par mariage",
  groupSworn: "Fidèles",
  groupFormer: "Anciens membres",
  groupNoMembers: "Aucun membre connu pour l'instant.",
  title: "Titre",
  newInBook: "Nouveau dans ce tome",
  notToConfuse: "À ne pas confondre avec",
  groupBy: "Regrouper",
  groups: { name: "Par nom", family: "Par famille", side: "Par camp", allegiance: "Par allégeance" } as Record<GroupBy, string>,
  groupByLabel: (label: string) => `Par ${label.toLowerCase()}`,
  otherGroup: "Autres",
  relation: (type: RelationType, gender?: Gender) =>
    pick(
      ({
        spouse: { f: "Épouse", m: "Époux", any: "Conjoint" },
        parent: { f: "Mère", m: "Père", any: "Parent" },
        child: { f: "Fille", m: "Fils", any: "Enfant" },
        sibling: { f: "Sœur", m: "Frère", any: "Fratrie" },
        mentor: { f: "Mentore", m: "Mentor", any: "Mentor" },
        student: { f: "Élève", m: "Élève", any: "Élève" },
      } as Record<RelationType, Gendered>)[type],
      gender,
    ),
  favorite: "Épingler",
  unfavorite: "Désépingler",
  markKnown: "Je sais qui c'est",
  unmarkKnown: "Je ne m'en souviens plus",
  markKnownShort: "Connu",
  unmarkKnownShort: "Oublié",
  hintSwipe: "Astuce : glissez un personnage vers la gauche pour le marquer comme connu ou l'épingler. Glissez jusqu'au bout pour « Je sais qui c'est ».",
  newInfo: "Nouveau",
  acknowledge: "Marquer comme vu",
  pinned: "Épinglés",
  everyone: "Tous les personnages",
  hideKnown: "Masquer les connus",
  showKnown: (n: number) => `Afficher les connus (${n})`,
  gotIt: "Compris",
  welcome: "Choisissez le tome que vous lisez : Saga ne vous montrera que ce que vous savez déjà.",
  hintFavorite: "Les personnages épinglés restent en haut de la liste.",
  hintKnown: "Ce personnage passe en fin de liste. Une pastille « Nouveau » vous signalera toute nouvelle information sur lui.",
  help: "Comment ça marche",
  helpSections: [
    {
      title: "Sans divulgâcheur",
      body: "Choisissez le tome que vous lisez. Saga n'affiche que ce que vous savez au début de ce tome : ce qu'un tome révèle n'apparait qu'à partir du tome suivant. Les personnages pas encore introduits n'apparaissent nulle part, même dans la recherche.",
    },
    {
      title: "Divulgâcheurs",
      body: "« Rien » montre ce que vous savez au début du tome. « Tome fini » ajoute ce que le tome actuel révèle, pour vous rafraichir la mémoire. « Tout » dévoile la série entière : un bandeau le rappelle tant qu'il est actif. Ce réglage se trouve dans les réglages.",
    },
    {
      title: "Épingler et « Je sais qui c'est »",
      body: "L'étoile garde un personnage en haut de la liste. Le crochet envoie en fin de liste un personnage que vous connaissez déjà, pour laisser la place à ceux que vous cherchez. Si un nouveau tome révèle quelque chose sur lui, une pastille « Nouveau » vous le signale. Sur un écran tactile, glissez le personnage vers la gauche pour accéder à ces deux actions, ou jusqu'au bout pour le marquer comme connu.",
    },
    {
      title: "Langue et édition",
      body: "La langue de l'application concerne les menus et les descriptions. L'édition lue concerne les noms, surnoms et termes de l'univers : vous pouvez lire en anglais avec des descriptions en français. La recherche fouille toutes les éditions.",
    },
  ],
};

type Strings = typeof fr;

const en: Strings = {
  tagline: (book, title) => `Book ${book}, ${title}: only what you already know.`,
  searchPlaceholder: "Name, nickname…",
  searchLabel: "Search for a character",
  clearSearch: "Clear search",
  currentBook: "Current book",
  lastWatched: "Last episode watched",
  currentChapter: "Current chapter",
  section: (id) => (id === "p" ? "Prologue" : id === "e" ? "Epilogue" : /^c\d+$/.test(id) ? `Chapter ${id.slice(1)}` : id.charAt(0).toUpperCase() + id.slice(1)),
  episode: (n) => `Episode ${n}`,
  series: "Series",
  spoilerLevel: "Spoilers",
  spoilerHelp: "What Saga shows you of the chosen book. This setting applies to this series only.",
  spoilers: { none: "None", finished: "Book done", all: "All" },
  allBanner: "“All” mode: the whole series is revealed.",
  noResults: "No matching character. Try a nickname.",
  roles: { protagonist: "Protagonist", narrator: "Narrator" },
  dead: "Dead",
  previousNames: (n) => `Former names (${n})`,
  hidePreviousNames: "Hide former names",
  expandCard: "Show the full card",
  collapseCard: "Collapse the card",
  settings: "Settings",
  back: "Back",
  language: "App language",
  languageHelp: "Menus and character descriptions.",
  edition: "Edition you read",
  editionHelp: "Names, nicknames, titles and world terms, as they appear in your book.",
  languages: { fr: "Français", en: "English" },
  editions: { en: "English (original)", fr: "French" },
  storageNote: "Your settings are stored only in this browser.",
  reset: "Reset settings",
  groupRoles: { family: "Family", people: "People", schoolHouse: "House", side: "Side", allegiance: "Allegiance", office: "Office", caste: "Caste" },
  formerGroups: "Formerly",
  groupWords: "Words",
  groupSeat: "Seat",
  groupRegion: "Region",
  groupMembers: "Members",
  groupByMarriage: "By marriage",
  groupSworn: "Sworn",
  groupFormer: "Former members",
  groupNoMembers: "No known member yet.",
  title: "Title",
  newInBook: "New in this book",
  notToConfuse: "Not to be confused with",
  groupBy: "Group",
  groups: { name: "By name", family: "By family", side: "By side", allegiance: "By allegiance" },
  groupByLabel: (label) => `By ${label.toLowerCase()}`,
  otherGroup: "Others",
  relation: (type, gender) =>
    pick(
      ({
        spouse: { f: "Wife", m: "Husband", any: "Spouse" },
        parent: { f: "Mother", m: "Father", any: "Parent" },
        child: { f: "Daughter", m: "Son", any: "Child" },
        sibling: { f: "Sister", m: "Brother", any: "Sibling" },
        mentor: { f: "Mentor", m: "Mentor", any: "Mentor" },
        student: { f: "Student", m: "Student", any: "Student" },
      } as Record<RelationType, Gendered>)[type],
      gender,
    ),
  favorite: "Pin",
  unfavorite: "Unpin",
  markKnown: "I know who this is",
  unmarkKnown: "I don't remember anymore",
  markKnownShort: "Known",
  unmarkKnownShort: "Forget",
  hintSwipe: "Tip: swipe a character to the left to mark them as known or pin them. Swipe all the way for “I know who this is”.",
  newInfo: "New",
  acknowledge: "Mark as seen",
  pinned: "Pinned",
  everyone: "All characters",
  hideKnown: "Hide known",
  showKnown: (n) => `Show known (${n})`,
  gotIt: "Got it",
  welcome: "Pick the book you are reading: Saga will only show what you already know.",
  hintFavorite: "Pinned characters stay at the top of the list.",
  hintKnown: "This character moves to the end of the list. A “New” badge will flag any new information about them.",
  help: "How it works",
  helpSections: [
    {
      title: "Spoiler-free",
      body: "Pick the book you are reading. Saga only shows what you know at the start of that book: whatever a book reveals appears from the next book on. Characters not introduced yet appear nowhere, not even in search.",
    },
    {
      title: "Spoiler levels",
      body: "“None” shows what you know at the start of the book. “Book done” adds what the current book reveals, to refresh your memory. “All” reveals the whole series: a banner reminds you while it is on. You will find this in the settings.",
    },
    {
      title: "Pin and “I know who this is”",
      body: "The star keeps a character at the top of the list. The check mark sends a character you already know to the end of the list, leaving room for the ones you are looking for. If a new book reveals something about them, a “New” badge tells you. On a touch screen, swipe the character to the left for both actions, or all the way to mark them as known.",
    },
    {
      title: "Language and edition",
      body: "The app language covers menus and descriptions. The edition covers names, nicknames and world terms: you can read in English with descriptions in French. Search looks through every edition.",
    },
  ],
};

export const STRINGS: Record<Language, Strings> = { fr, en };

// Libellés d'une série télé : une saison remplace le tome, le doublage remplace l'édition.
const frTv: Partial<Strings> = {
  tagline: (_episode, code) => `Vu jusqu'à ${code} : seulement ce que vous avez déjà vu.`,
  currentBook: "Saison",
  spoilerHelp: "Ce que Saga vous montre au-delà du dernier épisode vu. Ce réglage vaut pour cette série seulement.",
  spoilers: { none: "Rien", finished: "Saison finie", all: "Tout" },
  newInBook: "Nouveau dans cet épisode",
  welcome: "Choisissez le dernier épisode que vous avez vu : Saga ne vous montrera que ce que vous savez déjà.",
  edition: "Version",
  editionHelp: "Noms, surnoms, titres et termes de l'univers, tels qu'on les entend dans la version que vous regardez.",
  editions: { en: "Originale (anglaise)", fr: "Doublée en français" },
  helpSections: [
    {
      title: "Sans divulgâcheur",
      body: "Choisissez le dernier épisode que vous avez vu. Saga n'affiche que ce qui s'est passé jusqu'à cet épisode inclus. Les personnages pas encore apparus n'apparaissent nulle part, même dans la recherche.",
    },
    {
      title: "Divulgâcheurs",
      body: "« Rien » montre ce que vous avez vu jusqu'au dernier épisode choisi. « Saison finie » ajoute le reste de la saison, pour vous rafraichir la mémoire. « Tout » dévoile la série entière : un bandeau le rappelle tant qu'il est actif. Ce réglage se trouve dans les réglages.",
    },
    {
      title: "Épingler et « Je sais qui c'est »",
      body: "L'étoile garde un personnage en haut de la liste. Le crochet envoie en fin de liste un personnage que vous connaissez déjà, pour laisser la place à ceux que vous cherchez. Si un nouvel épisode révèle quelque chose sur lui, une pastille « Nouveau » vous le signale. Sur un écran tactile, glissez le personnage vers la gauche pour accéder à ces deux actions, ou jusqu'au bout pour le marquer comme connu.",
    },
    {
      title: "Langue et version",
      body: "La langue de l'application concerne les menus et les descriptions. La version concerne les noms, surnoms et termes de l'univers : vous pouvez regarder en version originale avec des descriptions en français. La recherche fouille toutes les versions.",
    },
  ],
};

const enTv: Partial<Strings> = {
  tagline: (_episode, code) => `Watched up to ${code}: only what you have already seen.`,
  currentBook: "Season",
  spoilerHelp: "What Saga shows you beyond the last episode watched. This setting applies to this series only.",
  spoilers: { none: "None", finished: "Season done", all: "All" },
  newInBook: "New in this episode",
  welcome: "Pick the last episode you watched: Saga will only show what you already know.",
  edition: "Version",
  editionHelp: "Names, nicknames, titles and world terms, as you hear them in the version you watch.",
  editions: { en: "Original (English)", fr: "French dub" },
  helpSections: [
    {
      title: "Spoiler-free",
      body: "Pick the last episode you watched. Saga only shows what happened up to and including that episode. Characters who have not appeared yet appear nowhere, not even in search.",
    },
    {
      title: "Spoiler levels",
      body: "“None” shows what you have seen up to the chosen episode. “Season done” adds the rest of the season, to refresh your memory. “All” reveals the whole series: a banner reminds you while it is on. You will find this in the settings.",
    },
    {
      title: "Pin and “I know who this is”",
      body: "The star keeps a character at the top of the list. The check mark sends a character you already know to the end of the list, leaving room for the ones you are looking for. If a new episode reveals something about them, a “New” badge tells you. On a touch screen, swipe the character to the left for both actions, or all the way to mark them as known.",
    },
    {
      title: "Language and version",
      body: "The app language covers menus and descriptions. The version covers names, nicknames and world terms: you can watch the original with descriptions in French. Search looks through every version.",
    },
  ],
};

/**
 * Interface strings, worded for novels or for a TV show, with the series' own names
 * for the lines of the card (a family called a house, for instance).
 */
export function stringsFor(language: Language, series: Pick<Series, "medium" | "groupLabels">): Strings {
  const base = series.medium === "tv" ? { ...STRINGS[language], ...(language === "fr" ? frTv : enTv) } : STRINGS[language];
  const own = Object.fromEntries(Object.entries(series.groupLabels).map(([role, label]) => [role, label[language]]));
  const groupRoles = { ...base.groupRoles, ...own };
  return {
    ...base,
    groupRoles,
    groups: { ...base.groups, family: base.groupByLabel(groupRoles.family), side: base.groupByLabel(groupRoles.side), allegiance: base.groupByLabel(groupRoles.allegiance) },
  };
}
