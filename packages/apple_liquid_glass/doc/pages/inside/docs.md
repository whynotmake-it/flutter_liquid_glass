---
title: How this site stays true
---

# How this site stays true

What the site reads from the code, what it compiles, and what makes its check fail.

People write these pages. The code they talk about changes under them. So one command, `npm run check`,
reads or runs whatever a machine can read or run, builds the site, and fails when something no longer
holds. This page is for you if you want to know how far to trust what you read here, or if you are
about to change it.

<dl class="figures not-content">
  {figures.map(([value, text]) => (
    
      <dt>{value}</dt>
      <dd>{text}</dd>
    
  ))}
</dl>

## What is checked

| On a page | Comes from | The check fails when |
| --- | --- | --- |
| The reference, and every table of parameters | The packages, through the Dart analyzer | A page asks for a parameter that is gone |
| A sample | The page's own text, compiled against the packages | It does not compile |
| A demo's code, its recording, its live version | One Dart file | The file does not compile, or has no recording |
| A name in `code type` | The list of public names | The name is not on it |
| A link | The built pages | The page or the heading is not there |
| The map of the site | The source files each page answers for | A public name belongs to no page |

## The reference is read, never typed

`tool/docs_api` opens the three packages in the Dart analyzer and writes down every public name: its
signature, the default of each parameter, what it inherits, its dartdoc. The reference is
that file as pages. The tables of parameters in the guide are cut from the same file, so a new default
shows here with the next build.

A dartdoc is therefore the first place to fix something. The page about a widget explains it, and its
table quotes the code.

## Every sample compiles

A sample may be a whole file, a few statements or one expression. The checker puts what is missing
around it, resolves it with the analyzer, and reports the errors at the line of the page. Take the
first import out of the first test on [Testing an app](testing/overview), and it says:

```text wrap
website/src/content/docs/testing/overview.mdx:49: No import brings "MotionClock". (missing_import)
website/src/content/docs/testing/overview.mdx:55: No import brings "GlassSwitch". (missing_import)
```

A whole file has to import what it uses, because you will paste it. A shorter sample may take names
for granted, such as a page of your app. Those are declared in a file that belongs to the page. A name
that is neither there nor in a package does not compile.

The same pass knows what each word in a sample is. That is why you can click a class in the code and
arrive at its reference.

A sample of a test compiles like the rest. On the pages about [testing](testing/overview) the tests
were also run, and what they print is copied from a run.

## A demo is one file

`website/demos/lib/demos/` holds a Dart file for each demo. Three things come from it:

- **The code** is the marked part of the file, as it stands.
- **The recording** is that widget, drawn frame by frame with the real glass shader, while a script
  moves a finger over it. The clock stands still until the recorder has read a frame. Nothing is
  filmed, so the same file gives the same clip. On a Mac the GPU draws the frames, in an app that
  shows no window. Elsewhere `flutter_tester` draws them on the processor, which gives the same picture
  and takes ten times as long or more.
- **The live version** is the same widget built for the web, where it draws fake glass. A test lays
  each one out as wide as a phone and fails when something doesn't fit.

A recording keeps the digest of what it was made from: the demo, its script, the files of the demos
they import, and the code that stages and encodes it. When one of them changes, the digest no longer
matches, and the next `npm run media` draws the clip again. A change in the packages does not do that
by itself, as it would redraw every clip. The flag `--library` asks for it. So between two such runs a
clip can show the glass as it was a version ago.

## Glass you can tune is the package's shader

On some pages, such as [Light](renderer/light), and in the [glass lab](renderer/lab) you turn the
numbers of a glass and the picture follows. Flutter draws fake glass on the web, so there the browser
runs the shaders of `liquid_glass_renderer` itself, compiled for WebGL, with numbers from the
package's Dart code. The part Flutter's engine has in an app is written again for the page. That part
can drift, so `npm run webgl:compare` draws the same scenes in the browser and in Flutter and compares
their pixels. It needs a Mac and is run by hand, after a change to the renderer.

The lab also writes the Dart code of what you made. `npm run check:lab` takes the code of every preset
and of random settings, analyzes it, and compares the glass it describes with the glass on the page.

## Names are links

A name of the packages in code type turns into a link while the page is built: `GlassSwitch`,
`GlassSwitch.onChanged`, `showGlassSheet`. A name that looks like the packages' and is not in their
public API stops the build with the page and the name. So does a member its class does not have.

After the build another check opens every page and follows each link inside the site, headings
included.

## Every public name has a page

The <a href={sourceUrl('website/src/nav.mjs')}>site map</a> lists the source files each page answers
for. A new file that no page claims fails the check, with the names in it, so a widget cannot arrive
without someone deciding where it is explained. The list at the end of a page shows the names of its
files that the text did not reach.

## When it runs

A change to the packages or to the site runs the check in CI, on its pull request and again on `main`.
That run does without recordings. It also checks the lab's code.

Publishing is started by hand. It draws the clips whose demos changed, builds the live versions, runs
the check once more, this time with every recording required, and puts the site online.

On your machine, in `website/`:

```sh
npm ci
npm run webgl
DOCS_MEDIA=skip npm run check
```

`npm run webgl` builds the glass that runs in the browser. Leave `DOCS_MEDIA=skip` out once
`npm run media` has drawn the recordings. The first time it draws all of them, which took 36 minutes
on a Mac with an M3 Pro. After that it draws only what changed.

## What no check can hold

A sentence can still be wrong while every name in it exists. Numbers in the text come from the code or
from a test, and what a page says about iOS was measured, but nothing compares the sentence with them
again. If one is wrong, the link at the foot of the page opens its source for editing.
