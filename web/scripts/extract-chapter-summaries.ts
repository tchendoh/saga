// Extrait les résumés de chapitres téléchargés de chapter-summaries.com
// (sources/chapter-summaries/<série>/*.html) vers un JSON au même endroit.
// Usage : node scripts/extract-chapter-summaries.ts red-rising
// Les sources et le JSON restent hors du dépôt (dossier sources/ ignoré).
import { readdirSync, readFileSync, writeFileSync } from 'node:fs'
import { join } from 'node:path'

interface Chapter {
  section: number // numéro d'ancre sur la page (#section-N)
  type: string // chapter, prologue, epilogue... (data-section-type)
  title: string
  summary: string[]
  keyEvents: string[]
  characters: string[] // vide quand la page n'a pas de liste
}

interface Book {
  order: number
  slug: string
  chapters: Chapter[]
}

const series = process.argv[2] ?? 'red-rising'
// sources/ est à la racine du dépôt, quel que soit le dossier d'où le script est lancé.
const dir = join(import.meta.dirname, '../../sources/chapter-summaries', series)

// Décode les entités HTML courantes et retire les balises restantes
function text(html: string): string {
  return html
    .replace(/<[^>]+>/g, '')
    .replace(/&#(\d+);/g, (_, n: string) => String.fromCodePoint(Number(n)))
    .replace(/&quot;/g, '"')
    .replace(/&amp;/g, '&')
    .replace(/&lt;/g, '<')
    .replace(/&gt;/g, '>')
    .replace(/&nbsp;/g, ' ')
    .replace(/\s+/g, ' ')
    .trim()
}

// Contenu des <tag> trouvés dans le premier bloc <div class="className">
function items(section: string, className: string, tag: string): string[] {
  const block = section.match(new RegExp(`<div class="${className}">([\\s\\S]*?)</div>`))
  if (!block) return []
  return [...block[1].matchAll(new RegExp(`<${tag}>([\\s\\S]*?)</${tag}>`, 'g'))].map((m) =>
    text(m[1]),
  )
}

function parseBook(html: string): Chapter[] {
  const sections = html.matchAll(
    /<section class="chapter-summary[^"]*" id="section-(\d+)" data-section-type="([^"]*)">([\s\S]*?)<\/section>/g,
  )
  return [...sections].map(([, n, type, body]) => ({
    section: Number(n),
    type,
    title: text(body.match(/<span class="chapter-title">([\s\S]*?)<\/span>/)?.[1] ?? ''),
    summary: items(body, 'summary-text', 'p'),
    keyEvents: items(body, 'key-events', 'li'),
    characters: items(body, 'characters-introduced', 'li'),
  }))
}

const books: Book[] = readdirSync(dir)
  .filter((f) => /^\d+-.+\.html$/.test(f))
  .sort((a, b) => parseInt(a) - parseInt(b))
  .map((f) => ({
    order: parseInt(f),
    slug: f.replace(/^\d+-|\.html$/g, ''),
    chapters: parseBook(readFileSync(join(dir, f), 'utf8')),
  }))

const out = join(dir, 'chapters.json')
writeFileSync(out, JSON.stringify({ series, books }, null, 2) + '\n')
for (const b of books) {
  const withList = b.chapters.filter((c) => c.characters.length).length
  console.log(`${b.order}-${b.slug}: ${b.chapters.length} sections, ${withList} avec personnages`)
}
console.log(`→ ${out}`)
