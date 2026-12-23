const base = process.env.DOCS_BASE ?? '/';

export const site = {
  title: 'Liquid Glass',
  description:
    'iOS 27 Liquid Glass for Flutter: a renderer that bends what lies behind it, the controls, bars and presentations built on it, and the motion under them.',
  url: process.env.DOCS_URL ?? 'https://tembeon.github.io',
  base,
  repo: process.env.DOCS_REPO ?? 'https://github.com/Tembeon/flutter_liquid_glass',
  branch: process.env.DOCS_BRANCH ?? 'main',
};

export function href(path) {
  const prefix = base.endsWith('/') ? base.slice(0, -1) : base;
  return `${prefix}${path.startsWith('/') ? path : `/${path}`}`;
}

export function sourceUrl(path, line) {
  return `${site.repo}/blob/${site.branch}/${path}${line ? `#L${line}` : ''}`;
}

/** Where a sample's link to another file of the repository, `repo:<path>#L<line>`, leads; null for any other link. */
export function repoUrl(target) {
  const [, path, line] = /^repo:(.+)#L(\d+)$/.exec(target) ?? [];
  return path ? sourceUrl(path, line) : null;
}
