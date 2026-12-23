# The documentation site

An Astro site ([Starlight](https://starlight.astro.build)) over the three packages. Nothing on it is
typed twice: the reference is read out of the code, every Dart fence and demo is compiled against
the packages, names in the text are links the build checks, and every picture is a recording of the
demo whose code stands beside it.

## Where things are

| Path | What it holds |
| --- | --- |
| `src/nav.mjs` | the site map: topics, sidebar groups, pages, and which source files each page explains |
| `src/content/docs/<slug>.mdx` | the pages, one file per slug of the site map |
| `src/search-words.mjs` | what readers type for a page that its title does not say: `SnackBar` for Toast, "dark mode" for Theme |
| `demos/lib/demos/<area>/<name>.dart` | the demos, one file each ([how to write one](demos/README.md)) |
| `demos/record/<area>/<name>.dart` | what a finger does in a demo's recording |
| `src/components/` | what a page can use, below |
| `glass-webgl/` | the renderer's shaders and laws, built for the browser |
| `../tool/docs_api/` | reads the public API and compiles the samples |
| `src/generated/`, `public/media/`, `public/live/` | build output, never committed |

## Commands

Run them here, in `website/`. On a fresh clone, `melos bootstrap` at the root, `npm ci`, and
`flutter pub get` in `demos/` come first, then `npm run webgl`, `npm run api` and `npm run dev`. Until
`npm run media` has run, a demo shows its description in place of its recording, and until
`npm run live` has, "Try it" has nothing to open.

| Command | What it does |
| --- | --- |
| `npm run dev` | the site with live reload |
| `npm run api` | reads the packages' public API into `src/generated/api.json` |
| `npm run samples` | compiles every fence and demo, and resolves their names |
| `npm run package-docs` | writes the pages as Markdown into `packages/apple_liquid_glass/doc/`, where `dart run apple_liquid_glass:docs` reads them; commit what it writes. Needs the output of `api` and `samples` |
| `npm run media` | records the demos whose code changed; all of them take 36 minutes on an M3 Pro ([what it costs](demos/README.md#what-draws-it)) |
| `npm run media:check` | lists the recordings that are missing or stale |
| `npm run media:release -- owner/repo` | uploads the recordings to the release `docs-media`, where a deploy takes them from |
| `npm run live` | builds the demos for the web |
| `npm run webgl` | builds `glass-webgl/dist/`, the live glass of the home page, `<Tune>` and the lab ([how it works](glass-webgl/README.md)) |
| `npm run webgl:compare` | holds that glass against the renderer's own pixels |
| `npm run check:lab` | analyzes and runs the Dart the glass lab writes, for its presets and fifty random looks |
| `npm run check` | everything CI holds: strict build, coverage of the API, the pages in the package, links |

## Publishing

GitHub Pages gets the site from the `Docs` workflow, started by hand with `deploy`. Upload the recordings
first, since a deploy stops at a stale one:

```bash
npm run media
npm run media:release -- owner/repo
gh workflow run docs.yaml --repo owner/repo --ref main -f deploy=true
```

Without a Mac at hand, add `-f record=true`: the workflow then records on a GitHub runner, which takes
hours and needs one with Xcode 27 to be free.

## Writing a page

A page answers the question its reader came with, then shows everything there is to know. The reader
is a Flutter developer who may never have heard of the package. They skim: the first screen has to
be enough for the common case, and the details must be findable by heading.

### Front matter

```mdx
---
title: Switch
description: One sentence that says what it is and when to reach for it. It stands under the title.
---
```

### A widget's page, in this order

1. The lead demo, right after the front matter: the widget doing the thing it exists for.
2. "Use it": the shortest complete code, and the two or three parameters everybody needs.
3. One section per behavior or variant, named by what the reader wants ("Show a value beside the
   thumb", not "The label parameter"). Each with a demo or a short fence, and the detail that is
   not obvious: what happens on a drag that leaves the control, at large text, in a right-to-left
   language, inside a scroll view, when the value changes from outside, when disabled.
4. "Make it yours": the levels it has, with `<Levels>`: as iOS draws it, its style, your own parts,
   the raw behavior without a look. Then `<Params>` of the style, and what the theme gives.
5. "Keyboard, pointer and screen reader": keys, hover, focus, semantics, Reduce Motion and
   Reduce Transparency, text scaling, right to left. Only what the code does.
6. "Test it": the helper of `apple_liquid_glass_test` that drives it, in a real test.
7. "Reference": `<Params of="..."/>` of the widget, then `<ApiIndex />`.

Skip a part a widget does not have. Do not write a heading over nothing.

### Voice

- Talk to the reader as "you", in the present tense, in plain short words. Contractions are fine.
- Say what happens, then why. Prefer the concrete sentence: "The thumb lifts into a lens while a
  finger holds it" over "provides rich interactive feedback".
- No "simply", "just", "easily", "powerful", "seamless", "robust", "leverage", "delve", no
  exclamation marks, no rhetorical questions, no summary at the end of a page.
- Never "not X, but Y" for effect, never three adjectives in a row, never a heading ending in a
  colon. Sentence case for headings.
- ASCII only: `-` for a dash, straight quotes, three dots. No arrows and no emoji.
- A number comes with what it is of: device, scene, unit. Take numbers from the code or its tests.
  Anything about how iOS behaves is "measured", because it was.
- Every claim comes from the source, its dartdoc or its tests. Read the code of what you describe,
  the whole file. What you cannot find there, leave out.

### Code in a page

- A name of the packages in backticks (`GlassSwitch`, `GlassSwitch.onChanged`, `showGlassSheet`)
  becomes a link by itself. A name that does not exist fails the build, so write names whole.
- A ` ```dart ` fence is compiled. It may be a file, declarations, statements or one expression.
  Names it takes for granted (`bool wifi`, `List<Album> albums`, `class PumpPage`) go into the page's
  own `src/content/assume/<slug>.dart.txt`; what every page may use is in `assume.dart.txt`.
- Show the interesting lines only, and never a fence that only repeats a demo. The lead demo shows
  its whole code. Later ones mark the lines that matter (`// #docregion look` ... `// #enddocregion
  look`) and the page asks for them with `region="look"`; a click then opens the whole demo.
- The copy button of a demo brings the file's imports along, and a name from another file of the
  demos (`Photo`, a helper in `_places.dart`) links to that file, with a line under the code that
  says so. So a demo has to run once its reader has put a picture of their own in.
- Mark lines worth a look with `{2,4-6}` or `"text"` after `dart` on the fence.

### Components

Import from `~/components`, for example `import Demo from '~/components/Demo.astro';`.

| Component | What it shows |
| --- | --- |
| `<Demo id="switch/basic" alt="..." caption="..." code="open" region="..." />` | a demo: its recording in real glass, the live widget, its code. `alt` says what happens in it. `code` is `open` (more than 40 lines under a wide demo start closed), `closed` or `none`; `region` is a named part of the file |
| `<Levels stock="..." style="..." parts="..." raw="..." notes={{ style: '...' }} />` | the same control at up to four levels of customization, one demo id each; shows each demo's region `look` where it has one |
| `<Source path="packages/.../lamp_switch.dart" region="..." />` | a file of the repository, or a region of it |
| `<Params of="GlassSwitch" />` | a constructor's or function's parameters, read from the code |
| `<Fields of="GlassSwitchStyle" />` | a class's fields |
| `<Values of="GlassTone" />` | an enum's values or a class's constants |
| `<Subtypes of="GlassRenderer" />` | what implements a type |
| `<ApiIndex />` | every public name of the page's source files, one line each; the last thing on a page that owns names |
| `<Tune backdrop="grid" vary={['refractionHeight', 'refractionAmount']} alt="..." caption="..." />` | live glass from the renderer's own shader, to drag, with one to three values under it and the Dart that sets them; [its props](#live-glass) |
| `<Aside type="tip" title="...">` | `note`, `tip`, `caution` or `danger`, from `@astrojs/starlight/components`; for what costs the reader an hour if missed, at most two a page |

### Live glass

`<Tune>` runs the renderer's shader in the browser (`glass-webgl/`), so a page about glass can let
the reader change what it explains. Use it where a value of the renderer is the subject, and a
`<Demo>` where a widget is.

| Prop | What it takes |
| --- | --- |
| `vary` | one to three values, by their Dart names: `refractionHeight`, `refractionAmount`, `refractionFitsShape`, `blur`, `castsShadow`, `lift`, `open`, `lens.pull` and the lens's others, `colorModel`, `colorModel.saturation` and the direct model's others, `settings`, `blend`, `shape`, `radius`, `topRadius`, `bottomRadius`, `width`, `height`, `tint`, `visibility`, `sliderPosition`, `highContrast`, `reduceTransparency`, `reduceMotion`, `brightness`. Each has its range already; `{ of: 'blur', to: 12, step: 0.5, label: '...' }` changes it, `{ of: 'settings', options: ['ios27Regular', 'ios27Clear'] }` picks from the choices |
| `backdrop` | `grid` (the default) and `type` are drawn in the site's colors; `bloom`, `aurora`, `coast`, `city`, `alpine` and `dunes` are photos |
| `settings` | the glass, `{ kind: 'regular' }`, `clear`, `lens`, `switchThumb`, `sliderThumb`, `loupe` or `custom` with the fields of `LiquidGlassSettings.custom`. Left out, it is the kind `vary` needs |
| `shape`, `shapes` | one shape or several that fuse: `{ shape: 'capsule', width: 220, height: 96 }`, also `superellipse` and `rectangle` with a `radius`, and `oval`; `tint: '#ff9500b3'`; `x` and `y` are its middle, from the middle of the figure. Several without them stand in a row |
| `blend`, `theme`, `height` | the group's `blend` (20), `{ sliderPosition, highContrast, reduceTransparency, reduceMotion, brightness }` (the brightness follows the site unless given), and the figure's height in pixels (280) |

A value the kind of glass does not have, or a name that does not exist, fails the page.

### Demos

Make a demo for whatever moves, and for whatever a picture says better than a sentence. A still is
enough where nothing moves. Let every demo look like a piece of a real app: real labels, a real
page, a backdrop glass has something to bend. One idea per demo. [demos/README.md](demos/README.md)
is the contract.

### Before a page is done

- Every public name of the files the site map gives the page is explained on it, with the detail a
  reader would otherwise have to open the source for.
- `npm run samples -- --only widgets/switch` compiles, and the page builds with no `[docs]` warning.
- `npm run package-docs` has run, and what it wrote is in the same commit.
- You looked at each recording and at the page itself, light and dark, at 1440 and 390 wide.
