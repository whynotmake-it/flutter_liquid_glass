import { defineConfig } from 'astro/config';
import starlight from '@astrojs/starlight';
import { satteri } from '@astrojs/markdown-satteri';
import { apiReferences, knownNames } from './src/plugins/api-references.mjs';
import { href, site } from './src/site.mjs';
import { topics } from './src/nav.mjs';

const pages = topics.flatMap((topic) => topic.groups.flatMap((group) => group.pages));
const roots = new Set(topics.map((topic) => topic.href));
const redirects = {};
for (const { slug } of pages) {
  const folder = `/${slug.split('/')[0]}/`;
  if (!roots.has(folder)) redirects[folder] ??= href(`/${slug}/`);
}

export default defineConfig({
  site: site.url,
  base: site.base,
  trailingSlash: 'always',
  redirects,
  markdown: {
    processor: satteri({
      features: { smartPunctuation: false },
      hastPlugins: [apiReferences()],
    }),
  },
  integrations: [
    starlight({
      title: site.title,
      description: site.description,
      favicon: '/favicon.svg',
      social: [{ icon: 'github', label: 'GitHub', href: site.repo }],
      editLink: { baseUrl: `${site.repo}/edit/${site.branch}/website/` },
      lastUpdated: false,
      pagination: true,
      credits: false,
      disable404Route: true,
      tableOfContents: { minHeadingLevel: 2, maxHeadingLevel: 3 },
      customCss: ['./src/styles/fonts.css', './src/styles/theme.css', './src/styles/content.css'],
      routeMiddleware: './src/route-data.ts',
      components: {
        Header: './src/components/overrides/Header.astro',
        Sidebar: './src/components/overrides/Sidebar.astro',
        PageTitle: './src/components/overrides/PageTitle.astro',
        Footer: './src/components/overrides/Footer.astro',
        Head: './src/components/overrides/Head.astro',
        MobileMenuFooter: './src/components/overrides/MobileMenuFooter.astro',
        ThemeSelect: './src/components/overrides/ThemeSelect.astro',
        SiteTitle: './src/components/overrides/SiteTitle.astro',
        Search: './src/components/overrides/Search.astro',
      },
      sidebar: topics
        .filter((topic) => topic.groups.length > 0)
        .map((topic) => ({
          label: topic.title,
          items: topic.groups.map((group) => ({
            label: group.title,
            items: group.pages.map((page) => ({ label: page.title, link: `/${page.slug}/` })),
          })),
        })),
    }),
  ],
  devToolbar: { enabled: false },
  vite: {
    plugins: [knownNames()],
    build: { chunkSizeWarningLimit: 1500 },
    server: { fs: { allow: ['..'] }, watch: { ignored: ['**/website/demos/**', '**/website/dist/**'] } },
  },
});
