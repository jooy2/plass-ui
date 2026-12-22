import { existsSync, readdirSync, readFileSync } from 'node:fs';
import { writeFile } from 'node:fs/promises';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { withSidebar } from 'vitepress-sidebar';
import container from 'markdown-it-container';
import packageJson from '../../packages/react/package.json' with { type: 'json' };
import {
  defineConfig,
  HeadConfig,
  MarkdownRenderer,
  SiteData,
  TransformContext,
  UserConfig
} from 'vitepress';
import { withI18n } from 'vitepress-i18n';
import ReactPlugin from '@vitejs/plugin-react';
import type { VitePressI18nOptions } from 'vitepress-i18n/types';
import type { VitePressSidebarOptions } from 'vitepress-sidebar/types';
import {
  DEFAULT_FRAMEWORK,
  FRAMEWORK_HEAD_SCRIPT,
  FRAMEWORK_IDS,
  FRAMEWORKS
} from './data/frameworks';
import { localeOf, t, tf, type Locale, type StringKey } from './data/i18n';
import { propTables, type PropRow } from './data/props';
import { flutterPropTables } from './data/props-flutter';

const vitePressDir = dirname(fileURLToPath(import.meta.url));
const srcDir = resolve(vitePressDir, '..');
const rootDir = resolve(srcDir, '..');
/** The React package, which is what this site's live previews are built from. */
const reactDir = resolve(rootDir, 'packages/react');

const defaultLocale: string = 'en';
const supportLocales: string[] = [defaultLocale, 'ko'];

const siteUrl = packageJson.homepage.replace(/\/+$/, '');
/**
 * The repository's web page. `repository.url` is written the way npm wants a
 * clone address, `git+https://….git`, and a browser opens neither end of that.
 */
const repoUrl = packageJson.repository.url.replace(/^git\+/, '').replace(/\.git$/, '');
const editLinkPattern = `${repoUrl}/edit/main/docs/:path`;
const npmUrl = `https://www.npmjs.com/package/${packageJson.name}`;

/**
 * The pub.dev page, read off the Flutter package's own manifest rather than
 * written out — the two package names differ (`plass-ui` against `plass_ui`),
 * and one of them being wrong in the footer is exactly the kind of thing nobody
 * notices. No YAML parser for one line.
 */
const pubUrl = `https://pub.dev/packages/${
  readFileSync(resolve(rootDir, 'packages/flutter/pubspec.yaml'), 'utf8').match(
    /^name:\s*(\S+)/m
  )?.[1] ?? 'plass_ui'
}`;

/** The card image. A square mark, which is why the Twitter card is `summary`. */
const socialImage = `${siteUrl}/256x256.png`;

/**
 * Dart's own logo, for the pub.dev link in the navbar.
 *
 * A social link's icon is either a name VitePress ships or an SVG string, and
 * there is no name for pub.dev. `currentColor` on the path is what lets the
 * navbar hover it like the two icons beside it.
 */
const dartIcon =
  '<svg role="img" viewBox="0 0 24 24" xmlns="http://www.w3.org/2000/svg">' +
  '<title>pub.dev</title>' +
  '<path fill="currentColor" d="M4.105 4.105S9.158 1.58 11.684.316a3.1 3.1 0 0 1 1.481-.315c.766.047 ' +
  '1.677.788 1.677.788L24 9.948v9.789h-4.263V24H9.789l-9-9C.303 14.5 0 13.795 0 13.105c0-.319.18-.818' +
  '.316-1.105zm.679.679v11.787c.002.543.021 1.024.498 1.508L10.204 23h8.533v-4.263zm12.055-.678c-.899' +
  '-.896-1.809-1.78-2.74-2.643c-.302-.267-.567-.468-1.07-.462c-.37.014-.87.195-.87.195L6.341 4.105z"/>' +
  '</svg>';

/** A glob Vite can read on either platform — `resolve` gives Windows backslashes. */
const glob = (pattern: string) => resolve(rootDir, pattern).replaceAll('\\', '/');

/**
 * Every `@base-ui/react` subpath the library imports, read out of `src/`.
 *
 * These are reached only from a demo, which is reached only from a dynamic
 * import — so the dev server discovers them one at a time as previews mount,
 * and each discovery re-runs the dependency optimizer and reloads the page
 * underneath whoever is reading it. Listing them up front makes that one
 * pre-bundle at startup instead. Derived rather than written out, so a
 * component that starts using a new primitive is not a second edit here.
 */
function baseUiEntries(): string[] {
  const componentsDir = resolve(reactDir, 'src');
  const entries = new Set<string>();

  for (const file of readdirSync(componentsDir, { recursive: true, encoding: 'utf8' })) {
    if (!/\.tsx?$/.test(file)) {
      continue;
    }

    const source = readFileSync(resolve(componentsDir, file), 'utf8');

    for (const [, entry] of source.matchAll(/from '(@base-ui\/react\/[a-z-]+)'/g)) {
      entries.add(entry);
    }

    // And the grammars, which are `import()` rather than `from` — the core and
    // one module per language, all of them behind a dynamic import so that a
    // page which highlights nothing fetches nothing. Left out, the dev server
    // discovers each one the first time a preview shows that language and
    // reloads the page under the reader.
    for (const [, entry] of source.matchAll(/import\('(highlight\.js\/lib\/[a-z/]+)'\)/g)) {
      entries.add(entry);
    }
  }

  return [...entries].sort();
}

/**
 * What the components import at runtime, read off the React package's manifest.
 *
 * They are a sibling package, and Node resolution walks *up* from the importing
 * file — so `react` imported from `packages/react/src` never finds
 * `docs/node_modules`, and on a clean checkout it finds nothing at all. It only
 * works on a developer's machine because they have run `npm install` in
 * `packages/react` too, which is why this was invisible until CI ran it.
 *
 * `resolve.dedupe` is the fix and it is also the right one: it pins these to the
 * copy at this site's root, which is a single copy. Two Reacts in one bundle is
 * not a slower build, it is broken hooks.
 *
 * Derived rather than written out, so a component that takes a new dependency
 * is not a second edit here.
 */
function componentDependencies(): string[] {
  return [
    ...Object.keys(packageJson.dependencies ?? {}),
    ...Object.keys(packageJson.peerDependencies ?? {})
  ].filter((name) => !name.startsWith('@types/'));
}

/**
 * The `id` a heading gets, and the target its `#link` has to hit.
 *
 * VitePress's own slug is `NFKD` — decompose, drop the combining marks, keep
 * the rest — which is right for Latin, where it is what turns `Café` into
 * `cafe`. It is wrong for Hangul: `NFKD` splits a syllable into its jamo,
 * those jamo are not combining marks so nothing removes them, and the id
 * comes out as a string of `U+1100` letters that *renders* identically to the
 * heading and matches nothing anybody would type. A Korean page's own table of
 * contents worked because VitePress wrote both ends of it; every `#anchor`
 * written by hand in a Markdown link silently scrolled nowhere.
 *
 * So the pipeline is VitePress's, with one step on the end: compose back to
 * `NFC`. Hangul jamo recombine into the syllables they came from; a stripped
 * Latin accent has nothing to recombine with, and the compatibility half of
 * `NFKD` — `ﬁ` to `fi`, `①` to `1` — is not canonical and does not come back.
 * Every ASCII id is byte-for-byte what it was.
 */
const rControl = /[\u0000-\u001f]/g;
const rSpecial = /[\s~`!@#$%^&*()\-_+=[\]{}|\\;:"'\u201c\u201d\u2018\u2019<>,.?/]+/g;
const rCombining = /[\u0300-\u036f]/g;

function slugify(text: string): string {
  return text
    .normalize('NFKD')
    .replace(rCombining, '')
    .replace(rControl, '')
    .replace(rSpecial, '-')
    .replace(/-{2,}/g, '-')
    .replace(/^-+|-+$/g, '')
    .replace(/^(\d)/, '_$1')
    .toLowerCase()
    .normalize('NFC');
}

/**
 * The words a heading's `id` is made from.
 *
 * `markdown-it-anchor` reads the plain text and the inline code of a heading
 * and nothing else, so a heading written as an `<Fw>` phrase, which is inline
 * HTML, had no words at all: every one got `id=""`, its `#` link pointed at the
 * top of the page, and the outline, which lists only headings with an id, left
 * it out. The phrase's default-framework variant is read in its place, so
 * `### <Fw react="onAdd" flutter="onAdded" />` is `#onadd` whichever framework
 * the reader has chosen, and a link to it stays put when they switch.
 */
const fwVariant = new RegExp(`<Fw\\b[^>]*\\b${DEFAULT_FRAMEWORK}="([^"]*)"`);

function headingText(tokens: { type: string; content: string }[]): string {
  return tokens
    .map((token) => {
      if (token.type === 'text' || token.type === 'code_inline') {
        return token.content;
      }

      return token.type === 'html_inline' ? (fwVariant.exec(token.content)?.[1] ?? '') : '';
    })
    .join('');
}

/** `/` for whichever locale is the default, `/{lang}/` for every other one. */
const localeBase = (lang: string) => (lang === defaultLocale ? '/' : `/${lang}/`);

const commonSidebarConfig: VitePressSidebarOptions = {
  collapsed: false,
  capitalizeFirst: true,
  useTitleFromFileHeading: true,
  useTitleFromFrontmatter: true,
  useFolderTitleFromIndexFile: true,
  // Without this the components group stops linking to the index page that
  // lists them all.
  useFolderLinkFromIndexFile: true,
  frontmatterOrderDefaultValue: 9,
  sortMenusByFrontmatterOrder: true
};

/**
 * The sidebar groups the folder tree cannot name.
 *
 * `design/` and `examples/` have no `index.md`, and browser support and the
 * changelog are loose pages, so none of them can take its heading from a page
 * the way every other group does. Left to the generator, `design/` would be
 * capitalised to "Design" over Korean pages and the loose pages would sit at the
 * root with no heading over them at all.
 *
 * `examples/` has no index on purpose: `/examples/` is not a page, it is the
 * three screens under it, and an index that said so in one line would be a page
 * a reader has to click through before reaching one.
 */
const groupLabels: Record<
  string,
  { overview: string; examples: string; hooks: string; design: string; more: string }
> = {
  en: {
    overview: 'All components',
    examples: 'Examples',
    hooks: 'Hooks',
    design: 'Design',
    more: 'Discover more'
  },
  ko: {
    overview: '모든 컴포넌트',
    examples: '예제',
    // Left in English, like every other technical term in the Korean docs.
    hooks: 'Hooks',
    design: '디자인',
    more: '더 알아보기'
  }
};

const vitePressSidebarConfig = [
  ...supportLocales.map((lang) => {
    return {
      ...commonSidebarConfig,
      // Relative to the working directory, which is this `docs/` folder —
      // `vitepress-sidebar` joins it onto `process.cwd()`.
      documentRootPath: `/${lang}`,
      resolvePath: localeBase(lang),
      ...(defaultLocale === lang ? {} : { basePath: localeBase(lang) })
    };
  })
];

/** The same three destinations in every locale, prefixed with its base. */
const navFor = (lang: string, labels: [string, string, string]) => [
  { text: labels[0], link: `${localeBase(lang)}guide/getting-started` },
  { text: labels[1], link: `${localeBase(lang)}examples/dashboard` },
  { text: labels[2], link: `${localeBase(lang)}components/` }
];

const vitePressI18nConfig: VitePressI18nOptions = {
  locales: supportLocales,
  rootLocale: defaultLocale,
  searchProvider: 'local',
  description: {
    ko: '유리와 그러데이션으로 만든 UI 컴포넌트 라이브러리입니다. 매끄러운 색 유리 표면, 자기 색으로 드리우는 그림자, 그리고 포인터를 따라오는 빛. React와 Flutter로 제공되며, 접근성과 테마를 갖췄고 다크 모드가 기본으로 지원됩니다.',
    en: 'A UI component library made of glass and gradients — smooth tinted surfaces, shadows in their own colour, and light that follows the pointer. Ships for React and for Flutter, accessible and themeable, dark mode built in.'
  },
  themeConfig: {
    ko: { nav: navFor('ko', ['가이드', '예제', '컴포넌트']) },
    en: { nav: navFor('en', ['Guide', 'Examples', 'Components']) }
  }
};

/* ---------------------------------------------------------------------------
 * Search engines
 *
 * Two things a documentation site gets wrong by default, and both of them are
 * per page rather than per site:
 *
 * - **Every page ships the same description.** VitePress falls back to the
 *   site's own whenever a page declares none, so every page carries one
 *   sentence between them and not one of them says what it is about. There is
 *   already a better sentence on nearly every page — the lede under the title,
 *   which is written to be exactly this — so it is read out of the source.
 * - **Nothing says the two locales are the same page.** Without `hreflang` a
 *   crawler has no reason to connect `/components/inputs/button` to its Korean
 *   counterpart, and treats them as two documents competing for one query.
 * ------------------------------------------------------------------------- */

/**
 * The BCP-47 tag the site itself declares for a locale — `en` → `en-US`.
 *
 * Read back off the resolved config rather than written out again, because
 * VitePress's own sitemap already emits `hreflang` from exactly these values.
 */
function langTagOf(siteData: SiteData, lang: string): string {
  return siteData.locales[lang === defaultLocale ? 'root' : lang]?.lang ?? lang;
}

/** `en/components/inputs/button.md` → `/components/inputs/button`. */
function pathOf(filePath: string): string {
  const [lang, ...rest] = filePath.split('/');
  const page = rest
    .join('/')
    .replace(/(^|\/)index\.md$/, '$1')
    .replace(/\.md$/, '');

  return `${localeBase(lang)}${page}`;
}

/** Everything below the locale folder — the part two locales have in common. */
function pageOf(filePath: string): string {
  return filePath.split('/').slice(1).join('/');
}

/**
 * Inline Markdown and HTML dropped: a `<meta>` carries text and nothing else.
 *
 * A tag leaves nothing in its place. The ones a lede is written with are inline
 * (`<code>`, `<em>`, `<strong>`), so the spaces that belong round them are
 * already in the text, and one put in for the tag landed before the comma or
 * the Korean particle that follows it.
 */
function plainText(source: string): string {
  return source
    .replace(/<[^>]+>/g, '')
    .replace(/!\[[^\]]*]\([^)]*\)/g, ' ')
    .replace(/\[([^\]]*)]\([^)]*\)/g, '$1')
    .replace(/[`*_]/g, '')
    .replace(/\s+/g, ' ')
    .trim();
}

/** Cut at a word boundary, to about what a result page will show whole. */
function clamp(text: string, limit = 160): string {
  if (text.length <= limit) {
    return text;
  }

  const cut = text.slice(0, limit);

  return `${cut.slice(0, cut.lastIndexOf(' ')).trimEnd()}…`;
}

/**
 * A page's own one-line summary.
 *
 * The lede is what a component page opens with, and it already says what the
 * component is and what it is for in one or two sentences. The pages that have
 * none — the guide, the design notes — open with the same thing written as
 * prose, so their first paragraph stands in.
 */
function summaryOf(filePath: string): string | undefined {
  const file = resolve(srcDir, filePath);

  if (!existsSync(file)) {
    return undefined;
  }

  const source = readFileSync(file, 'utf8');
  const lede = source.match(/<p class="plass-lede">([\s\S]*?)<\/p>/);

  if (lede) {
    return clamp(plainText(lede[1]));
  }

  // Frontmatter off, then the first block that is prose: not the title, not a
  // fenced example, not one of the Vue components a page is built out of.
  for (const block of source.replace(/^---\r?\n[\s\S]*?\r?\n---/, '').split(/\n\s*\n/)) {
    const trimmed = block.trim();

    if (!trimmed || /^[#<`:|>-]/.test(trimmed)) {
      continue;
    }

    const text = plainText(trimmed);

    if (text) {
      return clamp(text);
    }
  }

  return undefined;
}

/**
 * Pages whose body is the same English text in every locale.
 *
 * The changelog is written in English and copied into each locale's folder, so
 * the Korean copy is the English history under a Korean title. Declared as a
 * translation, it would be the same text indexed twice under two languages. So
 * every copy points its canonical at the default locale's page, and none of
 * them is offered as an alternate, in the head or in the sitemap.
 */
const untranslatedPages = new Set(['changelog.md']);

/**
 * The locales that have this page as a translation — a mirror is not a
 * guarantee, and a copy of an untranslated page is not a translation.
 */
function localesWith(filePath: string): string[] {
  const page = pageOf(filePath);

  if (untranslatedPages.has(page)) {
    return [];
  }

  return supportLocales.filter((lang) => existsSync(resolve(srcDir, lang, page)));
}

/** One entry of the sitemap, as `sitemap.transformItems` is handed it. Not exported by VitePress. */
type SitemapItem = Parameters<
  NonNullable<NonNullable<UserConfig['sitemap']>['transformItems']>
>[0][number];

/**
 * The sitemap as VitePress writes it, less the copies of an untranslated page.
 *
 * A sitemap lists canonical URLs, and a copy's canonical is the default
 * locale's page. VitePress also pairs the copies up as alternates of each other,
 * which is the claim `untranslatedPages` exists to take back.
 */
function sitemapItems(items: SitemapItem[]): SitemapItem[] {
  const canonical = new Set<string>();
  const copies = new Set<string>();

  for (const page of untranslatedPages) {
    for (const lang of supportLocales) {
      (lang === defaultLocale ? canonical : copies).add(pathOf(`${lang}/${page}`).slice(1));
    }
  }

  return items
    .filter((item) => !copies.has(item.url))
    .map((item) => (canonical.has(item.url) ? { url: item.url, lastmod: item.lastmod } : item));
}

/* ---------------------------------------------------------------------------
 * The props tables
 * ------------------------------------------------------------------------- */

/** `<PropsTable name="PlButton" />` — the one shape every page writes. */
const propsTagPattern = /<PropsTable\s+name="([^"]+)"\s*\/>/g;

/** Which table each framework reads. One entry per id in `frameworks.ts`. */
const propsByFramework: Record<string, Record<string, PropRow[]>> = {
  react: propTables,
  flutter: flutterPropTables
};

/** The four columns, in the order the table draws them. */
const propsColumns: StringKey[] = [
  'propColumn',
  'typeColumn',
  'defaultColumn',
  'descriptionColumn'
];

function escapeHtml(value: string): string {
  return value
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;');
}

/** Which language a page is in, from whichever path the caller put in `env`. */
function localeOfPage(path: string | undefined): Locale {
  const relative = path?.startsWith(srcDir) ? path.slice(srcDir.length + 1) : (path ?? '');

  return localeOf(relative.split(/[\\/]/)[0]);
}

function propsRow(row: PropRow, locale: Locale): string {
  // The space either side of the asterisk is deliberate: `variant*` reads as a
  // prop whose name ends in one.
  //
  // The word rather than the mark for a screen reader: an asterisk is read as
  // "star" or skipped, and a `title` is a tooltip a pointer has to hover for,
  // which a touch reader never gets at all.
  const required = row.required
    ? `<span class="plass-props-required" aria-hidden="true"> * </span>` +
      `<span class="plass-sr-only">${escapeHtml(t(locale, 'required'))}</span>`
    : '';

  const shared = row.shared
    ? `<span class="plass-props-shared" title="${escapeHtml(t(locale, 'sharedTitle'))}">` +
      `${escapeHtml(t(locale, 'sharedTag'))}</span>`
    : '';

  return (
    '<tr>' +
    `<td><span class="plass-props-name">${escapeHtml(row.name)}</span>${required}${shared}</td>` +
    `<td class="plass-props-type">${escapeHtml(row.type)}</td>` +
    `<td class="plass-props-default">${escapeHtml(row.default ?? '—')}</td>` +
    `<td class="plass-props-desc">${escapeHtml(row.description[locale])}</td>` +
    '</tr>'
  );
}

/**
 * One component's props, once per framework, as finished HTML.
 *
 * Every framework's table is rendered and CSS displays one of them, for the
 * reasons in `styles/framework.css`. A framework the component has not reached
 * yet gets a note instead of an empty table — the absence is information, and a
 * table with no rows in it reads as a bug.
 *
 * `v-pre` because the rows are data rather than a template: it keeps a `{` in a
 * type or a description from ever being read as an interpolation, and it lets
 * Vue carry the whole table as one static node instead of a hundred.
 */
function propsTable(name: string, locale: Locale): string {
  const head = propsColumns.map((key) => `<th>${escapeHtml(t(locale, key))}</th>`).join('');

  return FRAMEWORKS.map((framework) => {
    const rows = propsByFramework[framework.id]?.[name] ?? [];

    const body = rows.length
      ? `<table><thead><tr>${head}</tr></thead>` +
        `<tbody>${rows.map((row) => propsRow(row, locale)).join('')}</tbody></table>`
      : `<p class="plass-fw-missing">${escapeHtml(
          tf(locale, 'propsMissing', { component: name, framework: framework.label })
        )}</p>`;

    return `<div class="plass-props plass-fw" data-fw="${framework.id}" v-pre>${body}</div>`;
  }).join('\n');
}

/**
 * Writes the props tables into the page while it is being rendered.
 *
 * A props table has nothing to decide once the page is built: the rows are
 * fixed, the language is the folder the page is in, and which framework's table
 * shows is settled by CSS. It used to be a Vue component, and because that
 * component is registered for every page it took the rows for all 130
 * components into the theme's chunk — half a megabyte, preloaded on the home
 * page. Rendered here instead, each page carries its own table and nothing
 * carries the rest, and the table is in the HTML for a reader whose JavaScript
 * has not arrived and for a crawler that never runs any.
 */
function propsTables(md: MarkdownRenderer): void {
  md.core.ruler.push('props-tables', (state): void => {
    const env = state.env as { realPath?: string; relativePath?: string } | undefined;
    const locale = localeOfPage(env?.realPath ?? env?.relativePath);

    const write = (token: { type: string; content: string; children?: unknown }): void => {
      if (token.type === 'html_block' || token.type === 'html_inline') {
        token.content = token.content.replace(propsTagPattern, (_, name: string) =>
          propsTable(name, locale)
        );
      }

      (token.children as (typeof token)[] | null)?.forEach(write);
    };

    state.tokens.forEach(write);
  });
}

/** What the package is, for the one page in each locale that is about it. */
function structuredData(description: string, url: string) {
  return {
    '@context': 'https://schema.org',
    '@type': 'SoftwareSourceCode',
    name: 'Plass',
    description,
    url,
    codeRepository: repoUrl,
    programmingLanguage: ['TypeScript', 'Dart'],
    runtimePlatform: ['React', 'Flutter'],
    license: 'https://opensource.org/licenses/MIT',
    author: { '@type': 'Organization', name: 'CDGet', url: 'https://cdget.com' },
    sameAs: [repoUrl, npmUrl, pubUrl]
  };
}

/**
 * The half of the metadata that is different on every page.
 *
 * Only runs at build time — `transformPageData` is what the dev server sees —
 * so the tags below are checked by reading a built page, not the preview.
 */
function transformHead({ pageData, siteData, title, description }: TransformContext): HeadConfig[] {
  const { filePath } = pageData;

  // A dynamic route, or the built-in 404: no source file, so no canonical URL
  // and nothing to point an alternate at.
  if (!filePath) {
    return [];
  }

  const lang = filePath.split('/')[0];
  const url = untranslatedPages.has(pageOf(filePath))
    ? `${siteUrl}${pathOf(`${defaultLocale}/${pageOf(filePath)}`)}`
    : `${siteUrl}${pathOf(filePath)}`;
  const translations = localesWith(filePath);

  // Open Graph writes a BCP-47 tag with an underscore in it, and nothing else.
  const ogLocale = (of: string) => langTagOf(siteData, of).replace('-', '_');

  const head: HeadConfig[] = [
    // VitePress writes this one itself, and puts the text in the attribute as it
    // stands, so a description that quotes something ended at its first `"`. It
    // leaves the tag out when the head already holds one, and a tag from here is
    // escaped like the rest.
    ['meta', { name: 'description', content: description }],
    ['link', { rel: 'canonical', href: url }],
    ['meta', { property: 'og:url', content: url }],
    ['meta', { property: 'og:title', content: title }],
    ['meta', { property: 'og:description', content: description }],
    ['meta', { property: 'og:locale', content: ogLocale(lang) }],
    ['meta', { name: 'twitter:title', content: title }],
    ['meta', { name: 'twitter:description', content: description }]
  ];

  for (const other of translations) {
    head.push([
      'link',
      {
        rel: 'alternate',
        hreflang: langTagOf(siteData, other),
        href: `${siteUrl}${pathOf(`${other}/${pageOf(filePath)}`)}`
      }
    ]);

    if (other !== lang) {
      head.push(['meta', { property: 'og:locale:alternate', content: ogLocale(other) }]);
    }
  }

  // Which one a crawler should serve to a reader it cannot place. The default
  // locale is the one that is served from `/`.
  if (translations.includes(defaultLocale)) {
    head.push([
      'link',
      {
        rel: 'alternate',
        hreflang: 'x-default',
        href: `${siteUrl}${pathOf(`${defaultLocale}/${pageOf(filePath)}`)}`
      }
    ]);
  }

  if (pageData.frontmatter.layout === 'home') {
    head.push([
      'script',
      { type: 'application/ld+json' },
      JSON.stringify(structuredData(description, url))
    ]);
  }

  return head;
}

/**
 * The AI crawlers `robots.txt` names, and whether each may read the site.
 *
 * Told apart by what their vendors say they do. One that collects content to
 * train a model is refused. One that loads a page because somebody asked an
 * assistant about it, or indexes the site so an assistant can find it, is let
 * in. Every other crawler, the search engines among them, falls to `*` and is
 * let in too.
 */
const crawlers: readonly (readonly [agent: string, allowed: boolean])[] = [
  ['GPTBot', false],
  ['ClaudeBot', false],
  ['Google-Extended', false],
  ['ChatGPT-User', true],
  ['Claude-User', true],
  ['OAI-SearchBot', true],
  ['Claude-SearchBot', true]
];

// Ref: https://vitepress.dev/reference/site-config
const vitePressConfig: UserConfig = {
  title: 'Plass UI',
  lastUpdated: true,
  outDir: '../docs-dist',
  cleanUrls: true,
  metaChunk: true,
  /**
   * The default locale is served from `/`, not from `/{lang}/`.
   *
   * This has to agree with two other things or every sidebar link 404s:
   * `vitepress-i18n` puts the root locale in `locales.root` (no path prefix),
   * and `vitepress-sidebar` is told to resolve its links against `/`. The
   * rewrite is what actually moves `docs/{defaultLocale}/**` there. Every other
   * locale keeps its folder as its prefix. Switching `defaultLocale` swings all
   * three together.
   */
  rewrites: {
    [`${defaultLocale}/:rest*`]: ':rest*'
  },
  head: [
    ['link', { rel: 'icon', type: 'image/png', sizes: '32x32', href: '/logo-32.png' }],
    ['link', { rel: 'icon', type: 'image/png', sizes: '16x16', href: '/logo-16.png' }],
    ['link', { rel: 'icon', type: 'image/png', sizes: '256x256', href: '/256x256.png' }],
    ['link', { rel: 'apple-touch-icon', sizes: '180x180', href: '/256x256.png' }],
    ['link', { rel: 'shortcut icon', href: '/favicon.ico' }],
    // `--plass-primary-solid`, as a literal: a `<meta>` cannot read a custom
    // property, and this is the one place in the site that has to repeat one.
    ['meta', { name: 'theme-color', content: '#3f63f2' }],
    // The half of the metadata that is the same on every page. The other half —
    // the canonical URL, the title, the description, the locale alternates — is
    // per page and lives in `transformHead`.
    ['meta', { property: 'og:type', content: 'website' }],
    ['meta', { property: 'og:site_name', content: 'Plass UI' }],
    ['meta', { property: 'og:image', content: socialImage }],
    ['meta', { property: 'og:image:width', content: '256' }],
    ['meta', { property: 'og:image:height', content: '256' }],
    ['meta', { property: 'og:image:alt', content: 'Plass' }],
    // `summary` and not `summary_large_image`: the image is a square mark, and
    // a wide card would letterbox it into a strip of background.
    ['meta', { name: 'twitter:card', content: 'summary' }],
    ['meta', { name: 'twitter:image', content: socialImage }],
    // Which framework's half of every page is displayed, applied to `<html>`
    // before the first paint. See `data/frameworks.ts`.
    ['script', {}, FRAMEWORK_HEAD_SCRIPT]
  ],
  sitemap: {
    hostname: packageJson.homepage,
    transformItems: sitemapItems
  },
  /**
   * `robots.txt`, written rather than committed.
   *
   * It names the sitemap, and the sitemap's own URL is already derived from
   * `package.json`. A copy of that host sitting in `public/` would be one more
   * place to forget when the site moves. It also tells the AI crawlers apart,
   * from `crawlers` above.
   */
  async buildEnd({ outDir }) {
    const groups = [...crawlers, ['*', true] as const].map(
      ([agent, allowed]) => `User-agent: ${agent}\n${allowed ? 'Allow' : 'Disallow'}: /`
    );

    await writeFile(
      resolve(outDir, 'robots.txt'),
      `${groups.join('\n\n')}\n\nSitemap: ${siteUrl}/sitemap.xml\n`
    );
  },
  /**
   * A description that is about this page rather than about the library.
   *
   * Runs in the dev server as well as in the build, which is what makes it the
   * right place for the description — `transformHead` would have to repeat the
   * fallback chain VitePress already applies to `pageData.description`.
   */
  transformPageData(pageData) {
    if (!pageData.description && pageData.filePath) {
      pageData.description = summaryOf(pageData.filePath) ?? '';
    }
  },
  transformHead,
  /**
   * `::: fw react` … `:::` — the block that only one framework sees.
   *
   * Both frameworks' blocks are in the document and CSS displays one of them,
   * which is what makes the switch instant and what keeps the two halves from
   * being two pages that drift apart. It also means the search index carries
   * both, so a reader looking up `onPressed` finds the button page whichever
   * framework they had selected.
   */
  markdown: {
    anchor: { slugify, getTokensText: headingText },
    config(md: MarkdownRenderer) {
      md.use(container, 'fw', {
        validate: (params: string) => /^fw(\s+\S+)+$/.test(params.trim()),
        render(tokens: { nesting: number; info: string }[], index: number) {
          const token = tokens[index];

          if (token.nesting !== 1) {
            return '</div>\n';
          }

          // `::: fw flutter`, and `::: fw react flutter` for a block both of
          // them want but nobody else does.
          const wanted = token.info
            .trim()
            .split(/\s+/)
            .slice(1)
            .filter((id) => FRAMEWORK_IDS.includes(id));

          return `<div class="plass-fw" data-fw="${wanted.join(' ')}">\n`;
        }
      });

      md.use(propsTables);
    }
  },
  /**
   * The docs render the real components, and the components are React. Every
   * live preview is a React island mounted by `theme/components/Demo.vue`, so
   * the site's Vite pipeline needs three things Vue alone does not give it: the
   * React plugin for the `.tsx` demos, an alias so those demos can `import
   * { PlButton } from 'plass-ui'` exactly as a consumer would, and the repository's
   * PostCSS config so Tailwind compiles the classes the library ships.
   */
  vite: {
    // Cast because VitePress 1.x ships its own copy of Vite: its `Plugin` type
    // is a different instance of the same shape from the one the React plugin
    // is built against, so the two are structurally identical and nominally
    // incompatible. Drops when VitePress and the repo share one Vite.
    plugins: [ReactPlugin() as never],
    resolve: {
      dedupe: componentDependencies(),
      alias: [
        // Anchored, so `plass-ui/styles.css` is not rewritten into the barrel too.
        // Pointing at the source rather than `dist/` is what lets a component
        // edit show up in the docs without a rebuild.
        { find: /^plass-ui$/, replacement: resolve(reactDir, 'src/index.ts') },
        {
          find: /^plass-ui\/locales$/,
          replacement: resolve(reactDir, 'src/locales/index.ts')
        }
      ]
    },
    optimizeDeps: {
      // Every one of these is only ever reached through a dynamic import inside
      // a demo, so Vite would otherwise discover them mid-session and force a
      // reload. `react/jsx-dev-runtime` is what the demos' JSX compiles to.
      include: [
        'react',
        'react-dom/client',
        'react/jsx-runtime',
        'react/jsx-dev-runtime',
        ...baseUiEntries()
      ]
    },
    server: {
      fs: {
        /*
         * The components live in a sibling package.
         *
         * Vite's file-system allow-list defaults to the nearest workspace root,
         * which since `docs/` gained a `package.json` and a lockfile of its own
         * is this folder — so every import of `packages/react/src/**` is
         * refused before it is read. Opening the repository root is the same
         * access the previous single-package layout had.
         */
        allow: [rootDir]
      },
      warmup: {
        // The library is behind a dynamic import too, so the dev server would
        // not transform a single file of it until the first preview asks.
        clientFiles: [glob('packages/react/src/**/*.{ts,tsx}')]
      }
    }
  },
  themeConfig: {
    logo: { src: '/logo-32.png', width: 24, height: 24 },
    /**
     * `h2` and `h3`, nested.
     *
     * A component page is one `h2` — Examples — with a dozen `h3`s under it,
     * one per prop. At the default depth the outline lists four words for a
     * page that is twenty screens long, and the thing a reader came for, the
     * prop they are looking up, is never in it.
     */
    outline: { level: [2, 3] },
    editLink: {
      pattern: editLinkPattern
    },
    /*
     * One per place the library is published, plus the source.
     *
     * VitePress knows npm and GitHub by name and has never heard of pub.dev, so
     * that one arrives as a drawing. The drawing is Dart's, not Flutter's, and
     * the difference is the point: the link goes to a package on a *Dart*
     * registry, and the Flutter mark is already spoken for by the sidebar's
     * switch, where it means "the Flutter half of this page" rather than "the
     * package".
     */
    socialLinks: [
      { icon: 'npm', link: npmUrl },
      { icon: { svg: dartIcon }, link: pubUrl, ariaLabel: 'pub.dev' },
      { icon: 'github', link: repoUrl }
    ],
    footer: {
      message: 'Released under the MIT License',
      copyright: '© <a href="https://cdget.com">CDGet</a>'
    }
  }
};

/* ---------------------------------------------------------------------------
 * Sidebar post-processing
 *
 * `vitepress-sidebar` derives the menu from the folder tree, which gets three
 * things wrong for this site — and none of the three can be fixed by moving
 * files around without also changing a URL. So the generated tree is reshaped
 * here instead, once, for every locale.
 * ------------------------------------------------------------------------- */

interface GeneratedSidebarItem {
  text?: string;
  link?: string;
  items?: GeneratedSidebarItem[];
  collapsed?: boolean;
}

/**
 * `useFolderLinkFromIndexFile` points a folder at `components/index.md`, which
 * VitePress resolves to `/components/index` — a URL that only works because the
 * SPA router is forgiving about it. The canonical one, and the only one a
 * static host serves directly, is `/components/`.
 *
 * `collapsed` goes at the same time: VitePress draws the expand/collapse caret
 * for any item where `collapsed != null`, so the only way to have permanently
 * open groups with no toggle is for the key to be absent entirely.
 */
function cleanUpItems<T extends GeneratedSidebarItem>(items: T[]): T[] {
  return items.map((item) => {
    const cleaned = {
      ...item,
      ...(item.link ? { link: item.link.replace(/(^|\/)index\.md$/, '$1') } : {}),
      ...(item.items ? { items: cleanUpItems(item.items) } : {})
    };

    delete cleaned.collapsed;

    return cleaned;
  });
}

/** The first link anywhere in a subtree — how a group is identified below. */
function firstLink(item: GeneratedSidebarItem): string | undefined {
  return item.link ?? item.items?.map(firstLink).find(Boolean);
}

const startsWith = (prefix: string) => (item: GeneratedSidebarItem) =>
  firstLink(item)?.startsWith(prefix) ?? false;

/** Every page in a subtree, with the folder headings above them dropped. */
function flattenItems<T extends GeneratedSidebarItem>(items: T[]): T[] {
  return items.flatMap((item) => (item.items?.length ? flattenItems(item.items as T[]) : [item]));
}

/** By label, so a flat list of components can be scanned for a name. */
function byText(a: GeneratedSidebarItem, b: GeneratedSidebarItem): number {
  return (a.text ?? '').localeCompare(b.text ?? '');
}

/**
 * The component groups, in the order the menu lists them.
 *
 * Alphabetical is what the folder tree gives, and it opens the reference with
 * Charts — nine drawings ahead of the buttons and the fields a reader came for.
 * The curated order runs from the pieces a screen is assembled out of to the
 * sheets they sit on, with the charts beside those sheets and the transitions
 * last. A folder missing from this list still appears, after the ones named
 * here and in its own alphabetical place, so adding one never hides it.
 *
 * It has to agree with the gallery on `/components/`, which lists the same
 * groups in the same order from its own copy in `demos/component-index/all.tsx`.
 */
const componentGroupOrder = [
  'display',
  'feedback',
  'inputs',
  'layout',
  'navigation',
  'surfaces',
  'charts',
  'transitions'
];

/** Which folder a group's pages sit in: `/components/charts/line-chart` → `charts`. */
function groupFolder(item: GeneratedSidebarItem): string {
  return /(?:^|\/)components\/([^/]+)\//.exec(firstLink(item) ?? '')?.[1] ?? '';
}

/** By `componentGroupOrder`, with anything it does not name falling to the end. */
function byGroupOrder(a: GeneratedSidebarItem, b: GeneratedSidebarItem): number {
  const place = (item: GeneratedSidebarItem) => {
    const at = componentGroupOrder.indexOf(groupFolder(item));

    return at === -1 ? componentGroupOrder.length : at;
  };

  return place(a) - place(b) || byText(a, b);
}

/**
 * Guide, Examples, Components, Hooks, Design, Discover more, with the component
 * groups kept as headings inside Components.
 *
 * Most of that cannot be stated by the folder tree, which is what this function
 * is for:
 *
 * - **Examples comes before Components.** A reader who has not decided yet
 *   wants to see the library doing something before they are handed a hundred
 *   and thirty reference pages, and the folder tree sorts `components/` above
 *   `examples/` whichever way you name them.
 * - **The index page is an entry rather than the heading's link.** Left to the
 *   generator, `/components/` is only reachable by clicking the word
 *   "Components" above the menu, which does not look like a link and is easy to
 *   miss. It becomes a row of its own and the heading above it stops being
 *   clickable.
 * - **The component groups stay.** They are what say that a PlTextField is an
 *   input and a Card is a surface. What is flattened is only what is *inside* a
 *   group, so a folder that gains a subfolder does not push its pages a level
 *   deeper.
 * - **Hooks, Design and Discover more** are named here rather than by an
 *   `index.md`, for the reason `groupLabels` explains.
 * - **Hooks comes after Components**, because a hook is something a reader
 *   reaches for once a component has not answered their question — and every
 *   one of them is React-only, which is not the first thing to put in front of
 *   somebody reading the Flutter half of the site.
 *
 * Inside a group the pages are sorted by name rather than by their `order`
 * frontmatter, because nobody remembers where a component sits in a curated
 * order. `order` still decides inside Design.
 */
function arrangeSidebar<T extends GeneratedSidebarItem>(items: T[], lang: string): T[] {
  const labels = groupLabels[lang] ?? groupLabels[defaultLocale];

  const guide = items.find(startsWith('guide/'));
  const examples = items.find(startsWith('examples/'));
  const components = items.find(startsWith('components/'));
  const hooks = items.find(startsWith('hooks/'));
  const design = items.find(startsWith('design/'));
  const browserSupport = items.find(startsWith('browser-support'));
  const changelog = items.find(startsWith('changelog'));

  if (components) {
    // A child with children of its own is a group folder; a child with only a
    // link is a page sitting loose in `components/`, which stays where it is.
    const children = components.items ?? [];
    const groups = children.filter((item) => item.items?.length) as T[];
    const loose = children.filter((item) => !item.items?.length) as T[];

    for (const group of groups) {
      group.items = flattenItems(group.items ?? []).sort(byText);
    }
    groups.sort(byGroupOrder);

    const overview = components.link
      ? ({ text: labels.overview, link: components.link } as unknown as T)
      : undefined;
    delete components.link;

    components.items = [...([overview].filter(Boolean) as T[]), ...loose, ...groups];
  }

  if (examples) {
    examples.text = labels.examples;
  }

  if (hooks) {
    hooks.text = labels.hooks;
  }

  if (design) {
    design.text = labels.design;
  }

  // A loose page has no group of its own, so it is given one — the place
  // anything that is neither a guide nor a component ends up. The changelog
  // stays last, where a reader looks for it.
  const loosePages = [browserSupport, changelog].filter(Boolean) as T[];
  const more = loosePages.length
    ? ({ text: labels.more, items: loosePages } as unknown as T)
    : undefined;

  const moved = new Set(
    [guide, examples, components, hooks, design, browserSupport, changelog].filter(Boolean)
  );

  return [
    ...([guide, examples, components, hooks, design, more].filter(Boolean) as T[]),
    ...items.filter((item) => !moved.has(item))
  ];
}

const config = withSidebar(withI18n(vitePressConfig, vitePressI18nConfig), vitePressSidebarConfig);

const sidebar = config.themeConfig?.sidebar as
  Record<string, { items?: GeneratedSidebarItem[] } | GeneratedSidebarItem[]> | undefined;

if (sidebar) {
  for (const [path, group] of Object.entries(sidebar)) {
    // `/` is the default locale and `/{lang}/` is every other one — the same
    // mapping `localeBase` makes, read back the other way.
    const lang = path === '/' ? defaultLocale : path.replaceAll('/', '');

    if (Array.isArray(group)) {
      sidebar[path] = arrangeSidebar(cleanUpItems(group), lang);
    } else if (group?.items) {
      group.items = arrangeSidebar(cleanUpItems(group.items), lang);
    }
  }
}

export default defineConfig(config);
