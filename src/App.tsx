import { useEffect, useState } from "react";
import { CharacterRow } from "./components/CharacterRow";
import { GroupPage } from "./components/GroupPage";
import { HelpPage } from "./components/HelpPage";
import { Hint } from "./components/Hint";
import { SettingsPage } from "./components/SettingsPage";
import { stringsFor } from "./i18n";
import { allSeries } from "./model/data";
import { viewGroup } from "./model/group";
import { bookOf, bookStart, effectivePosition, episodeId, firstUnit, isNewIn, positionLabel, seasonOf, sections, storedPosition, units } from "./model/position";
import { bookNumber, inEdition } from "./model/text";
import { compareViews, groupViews, hasNewInfo, search, viewCharacter, withHomonyms, type CharacterView, type GroupBy } from "./model/view";
import { markHintSeen, markKnown, seriesProgress, toggleFavorite, unmarkKnown, type SeriesSettings } from "./settings/settings";
import { useSettings } from "./settings/useSettings";

const isTouch = typeof matchMedia !== "undefined" && matchMedia("(pointer: coarse)").matches;

export default function App() {
  const { settings, setSettings, reset } = useSettings();
  const [page, setPage] = useState<"list" | "settings" | "help">("list");
  const [query, setQuery] = useState("");
  const [hideKnown, setHideKnown] = useState(false);
  const [highlighted, setHighlighted] = useState<string | null>(null);
  // Groupe ouvert depuis une fiche (page de maison, de faction…), ou null pour la liste.
  const [openGroup, setOpenGroup] = useState<string | null>(null);

  useEffect(() => {
    if (!highlighted) return;
    const timer = setTimeout(() => setHighlighted(null), 1600);
    return () => clearTimeout(timer);
  }, [highlighted]);

  const goTo = (id: string) => {
    setQuery("");
    setHideKnown(false);
    setHighlighted(id);
    // Wait for the list to re-render without the search filter.
    requestAnimationFrame(() => document.getElementById(`char-${id}`)?.scrollIntoView({ behavior: "smooth", block: "center" }));
  };

  // Série active : celle des réglages, sinon la première où la personne a une progression, sinon la première chargée.
  const { series, characters, groups } =
    allSeries.find((s) => s.series.id === settings.activeSeries) ?? allSeries.find((s) => s.series.id in settings.series) ?? allSeries[0];
  const byId = new Map(characters.map((c) => [c.id, c]));

  const { language, edition } = settings;
  const t = stringsFor(language, series);
  const saved = seriesProgress(settings, series.id, firstUnit(series));
  // Une position inconnue (données modifiées depuis) ramène au point de départ.
  // Un tome seul (ancien réglage, avant les chapitres) devient sa première section, quand il en déclare.
  const savedBook = series.medium === "books" && !saved.book.includes(":") ? series.books.find((b) => b.id === saved.book) : undefined;
  const migrated = savedBook ? { ...saved, book: bookStart(savedBook) } : saved;
  const progress = units(series).includes(migrated.book) ? migrated : { ...migrated, book: firstUnit(series) };
  // Livres : le tome en cours. Télé : le dernier épisode vu (s03e08).
  const { book, level, favorites, known } = progress;
  const position = effectivePosition(series, book, level);
  const saveProgress = (next: SeriesSettings) => setSettings({ ...settings, series: { ...settings.series, [series.id]: next } });
  const dismiss = (hint: string) => setSettings(markHintSeen(settings, hint));
  const showHint = (hint: string) => !settings.seenHints.includes(hint);

  // « Par camp » n'est proposé que si la série a des camps ; un réglage resté sur « side » revient alors au nom.
  const groupOptions = (Object.keys(t.groups) as GroupBy[]).filter((by) => by !== "side" || series.groups.some((g) => g.kind === "side"));
  const groupBy: GroupBy = groupOptions.includes(settings.groupBy) ? settings.groupBy : "name";

  const views = withHomonyms(
    characters
      .map((character) => viewCharacter(series, character, position, edition, language, characters))
      .filter((view): view is CharacterView => view !== null)
      .sort(compareViews(language)),
  );

  const group = openGroup ? viewGroup(series, openGroup, groups.find((g) => g.id === openGroup), characters, position, edition, language) : null;
  if (group) {
    return (
      <div className="wrap">
        <GroupPage
          group={group}
          t={t}
          onBack={() => setOpenGroup(null)}
          onGoTo={(id) => {
            setOpenGroup(null);
            goTo(id);
          }}
        />
      </div>
    );
  }

  if (page === "help") {
    return (
      <div className="wrap">
        <HelpPage t={t} onBack={() => setPage("settings")} />
      </div>
    );
  }

  if (page === "settings") {
    return (
      <div className="wrap">
        <SettingsPage
          settings={settings}
          onChange={setSettings}
          onReset={reset}
          onBack={() => setPage("list")}
          onHelp={() => setPage("help")}
          level={level}
          onLevel={(value) => saveProgress({ ...progress, level: value })}
          t={t}
        />
      </div>
    );
  }

  const isKnown = (view: CharacterView) => view.id in known;
  const knownCount = views.filter(isKnown).length;
  const results = search(views, query).filter((view) => !(hideKnown && isKnown(view) && !favorites.includes(view.id)));
  const pinned = results.filter((view) => favorites.includes(view.id));
  // Characters the reader already knows go to the end; the sort is stable, so the usual order is kept within each group.
  const others = results
    .filter((view) => !favorites.includes(view.id))
    .sort((a, b) => Number(isKnown(a)) - Number(isKnown(b)));

  const renderRow = (view: CharacterView) => (
    <CharacterRow
      key={view.id}
      view={view}
      t={t}
      favorite={favorites.includes(view.id)}
      known={isKnown(view)}
      isNew={isKnown(view) && hasNewInfo(series, byId.get(view.id)!, storedPosition(series, known[view.id]), position)}
      onToggleFavorite={() => saveProgress(toggleFavorite(progress, view.id))}
      onToggleKnown={() => saveProgress(isKnown(view) ? unmarkKnown(progress, view.id) : markKnown(progress, view.id, positionLabel(series, position)))}
      onAcknowledge={() => saveProgress(markKnown(progress, view.id, positionLabel(series, position)))}
      newInBook={isNewIn(series, view.introducedIndex, book)}
      highlighted={highlighted === view.id}
      autoExpand={query.trim() !== "" && results.length === 1}
      onGoTo={goTo}
      onOpenGroup={(id) => {
        setOpenGroup(id);
        window.scrollTo(0, 0);
      }}
    />
  );
  const currentBook = series.books.find((b) => b.id === bookOf(book))!;
  const currentTitle = series.medium === "tv" ? book.toUpperCase() : inEdition(currentBook.title, edition);
  const season = series.books.find((b) => b.id === seasonOf(book))!;

  return (
    <div className="wrap">
      <header className="top">
        <div className="topline">
          {allSeries.length > 1 ? (
            <label className="eyebrow series">
              <span className="visually-hidden">{t.series}</span>
              <select value={series.id} onChange={(e) => setSettings({ ...settings, activeSeries: e.target.value })}>
                {allSeries.map(({ series: s }) => (
                  <option key={s.id} value={s.id}>
                    {inEdition(s.title, edition)} · {s.author}
                  </option>
                ))}
              </select>
            </label>
          ) : (
            <div className="eyebrow">
              {inEdition(series.title, edition)} · {series.author}
            </div>
          )}
          <button className="iconbtn" onClick={() => setPage("settings")} aria-label={t.settings} title={t.settings}>
            <svg width="20" height="20" viewBox="0 0 24 24" aria-hidden="true">
              <path
                fill="currentColor"
                d="M19.14 12.94a7.07 7.07 0 0 0 0-1.88l2.03-1.58a.5.5 0 0 0 .12-.64l-1.92-3.32a.5.5 0 0 0-.6-.22l-2.39.96a7.03 7.03 0 0 0-1.63-.94l-.36-2.54a.5.5 0 0 0-.5-.42h-3.84a.5.5 0 0 0-.5.42l-.36 2.54c-.59.24-1.13.56-1.63.94l-2.39-.96a.5.5 0 0 0-.6.22L2.71 8.84a.5.5 0 0 0 .12.64l2.03 1.58a7.07 7.07 0 0 0 0 1.88l-2.03 1.58a.5.5 0 0 0-.12.64l1.92 3.32c.13.22.39.3.6.22l2.39-.96c.5.38 1.04.7 1.63.94l.36 2.54c.05.24.25.42.5.42h3.84c.25 0 .45-.18.5-.42l.36-2.54c.59-.24 1.13-.56 1.63-.94l2.39.96c.22.08.47 0 .6-.22l1.92-3.32a.5.5 0 0 0-.12-.64l-2.03-1.58ZM12 15.5a3.5 3.5 0 1 1 0-7 3.5 3.5 0 0 1 0 7Z"
              />
            </svg>
          </button>
        </div>
        <h1>Saga</h1>
        <p className="sub">{t.tagline(series.medium === "tv" ? 0 : bookNumber(series, currentBook.id), currentTitle)}</p>
      </header>

      <div className="bar">
        <label className="search">
          <svg width="16" height="16" viewBox="0 0 16 16" aria-hidden="true">
            <path
              fill="currentColor"
              d="M10.68 11.74a6 6 0 1 1 1.06-1.06l3.04 3.04a.75.75 0 1 1-1.06 1.06l-3.04-3.04ZM11.5 7a4.5 4.5 0 1 0-9 0 4.5 4.5 0 0 0 9 0Z"
            />
          </svg>
          <input
            type="search"
            placeholder={t.searchPlaceholder}
            aria-label={t.searchLabel}
            value={query}
            onChange={(e) => setQuery(e.target.value)}
            autoComplete="off"
          />
          {query && (
            <button className="clear" onClick={() => setQuery("")} aria-label={t.clearSearch}>
              ×
            </button>
          )}
        </label>

        <div className="row2">
          {series.medium === "tv" ? (
            <>
              <label className="book">
                <span className="visually-hidden">{t.currentBook}</span>
                {/* Changer de saison ramène au premier épisode de cette saison. */}
                <select value={season.id} onChange={(e) => saveProgress({ ...progress, book: episodeId(e.target.value, 1) })}>
                  {series.books.map((b) => (
                    <option key={b.id} value={b.id}>
                      {inEdition(b.title, edition)}
                    </option>
                  ))}
                </select>
              </label>
              <label className="book">
                <span className="visually-hidden">{t.lastWatched}</span>
                <select value={book} onChange={(e) => saveProgress({ ...progress, book: e.target.value })}>
                  {Array.from({ length: season.episodes ?? 0 }, (_, i) => (
                    <option key={i} value={episodeId(season.id, i + 1)}>
                      {t.episode(i + 1)}
                    </option>
                  ))}
                </select>
              </label>
            </>
          ) : (
            <>
              <label className="book">
                <span className="visually-hidden">{t.currentBook}</span>
                {/* Changer de tome ramène à sa première section (prologue ou chapitre 1). */}
                <select value={currentBook.id} onChange={(e) => saveProgress({ ...progress, book: bookStart(series.books.find((b) => b.id === e.target.value)!) })}>
                  {series.books.map((b) => (
                    <option key={b.id} value={b.id}>
                      {bookNumber(series, b.id)}. {inEdition(b.title, edition)}
                    </option>
                  ))}
                </select>
              </label>
              {sections(currentBook).length > 0 && (
                <label className="book">
                  <span className="visually-hidden">{t.currentChapter}</span>
                  <select value={book} onChange={(e) => saveProgress({ ...progress, book: e.target.value })}>
                    {sections(currentBook).map((section) => (
                      <option key={section} value={`${currentBook.id}:${section}`}>
                        {t.section(section)}
                      </option>
                    ))}
                  </select>
                </label>
              )}
            </>
          )}
          <label className="book">
            <span className="visually-hidden">{t.groupBy}</span>
            <select value={groupBy} onChange={(e) => setSettings({ ...settings, groupBy: e.target.value as GroupBy })}>
              {groupOptions.map((value) => (
                <option key={value} value={value}>
                  {t.groups[value]}
                </option>
              ))}
            </select>
          </label>
          {knownCount > 0 && (
            <button className="chip" aria-pressed={hideKnown} onClick={() => setHideKnown(!hideKnown)}>
              {hideKnown ? t.showKnown(knownCount) : t.hideKnown}
            </button>
          )}
          <span className="count">{results.length}</span>
        </div>
      </div>

      {level === "all" && <p className="banner">{t.allBanner}</p>}

      <main>
        {showHint("welcome") && <Hint text={t.welcome} dismissLabel={t.gotIt} onDismiss={() => dismiss("welcome")} />}
        {favorites.length > 0 && showHint("favorite") && (
          <Hint text={t.hintFavorite} dismissLabel={t.gotIt} onDismiss={() => dismiss("favorite")} />
        )}
        {isTouch && !showHint("welcome") && showHint("swipe") && (
          <Hint text={t.hintSwipe} dismissLabel={t.gotIt} onDismiss={() => dismiss("swipe")} />
        )}
        {Object.keys(known).length > 0 && showHint("known") && (
          <Hint text={t.hintKnown} dismissLabel={t.gotIt} onDismiss={() => dismiss("known")} />
        )}

        {results.length === 0 && <p className="empty">{t.noResults}</p>}
        {pinned.length > 0 && (
          <section>
            <h2 className="group">{t.pinned}</h2>
            {pinned.map(renderRow)}
          </section>
        )}
        {others.length > 0 &&
          groupViews(others, groupBy, t.otherGroup).map((group, i) => (
            <section key={group.title ?? "all"}>
              {group.title ? (
                <h2 className="group">
                  {group.title} · {group.views.length}
                </h2>
              ) : (
                pinned.length > 0 && i === 0 && <h2 className="group">{t.everyone}</h2>
              )}
              {group.views
                .slice()
                .sort((a, b) => Number(isKnown(a)) - Number(isKnown(b)))
                .map(renderRow)}
            </section>
          ))}
      </main>
    </div>
  );
}
