# The renderer in a browser

`dist/liquid-glass.js` draws the glass of `liquid_glass_renderer` over a picture in a WebGL2 canvas.
The home page, `<Tune>` and the glass lab use it. Flutter's own web engine cannot: it draws fake
glass there, because the final shader does not compile to SkSL.

It is the package's own glass:

- The shaders are the files in `packages/liquid_glass_renderer/lib/assets/shaders`, compiled by
  Flutter's `impellerc` for OpenGL ES 3.
- Every number they take comes from the package's Dart code. `dart/` calls it (`resolveGlass`, the
  read layout, the shape encoding, the looks) and `dart compile js` turns that into `dist/laws.js`.
- What is written here is the part Flutter's engine does in an app: `src/liquid-glass.js` takes the
  copies, runs the blur passes, draws the atlas and puts the glass on the page. `shaders/` holds two
  small shaders for the shadows, which an app draws with a canvas.

| Command, in `website/` | What it does |
| --- | --- |
| `npm run webgl` | builds `dist/` (never committed), and fails where a uniform of a shader gets no value |
| `npm run webgl:compare` | draws `compare/scenes.json` here and in Flutter, compares the pixels, and fails where a scene drifted from `compare/measured.json` |

Both need Flutter, on the `PATH` or as `FLUTTER_ROOT`. Compare also needs Chrome Beta (or
`CHROME_CHANNEL`), `ffmpeg` and a Mac. It takes names of scenes, `--web-only` to keep Flutter's
last pictures, and `--accept` to write what it measured down as right: look at
`.compare/<scene>-compare.png` first (Flutter, the browser, and eight times their difference).

Run both after a change to the renderer. The build sees a uniform that changed its name or size. It
does not see one that changed its meaning, nor a change in the engine's own part: `dart/lib` repeats
private code of the package (how `shading.dart` packs uniforms, which blur a frame takes, what the
passes of `copy_levels` are given), and only the pixels show when that moves.

What it does not draw: the glow under a finger, outlines from a field, backdrop filters and fake
glass. A pane takes at most 16 shapes, the renderer's limit for one spot of the screen.
`src/liquid-glass.d.ts` is the API, and `demo.html` a page without the site around it.
