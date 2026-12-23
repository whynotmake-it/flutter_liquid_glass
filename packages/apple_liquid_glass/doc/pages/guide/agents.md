---
title: Working with AI agents
---

# Working with AI agents

The skills the packages ship for Claude Code, Codex, Cursor and others, a command that prints these docs in a terminal, and this site as plain text for any model.

*Recording: A Downloads page with a switch, a stepper and a list of rows. The stepper counts up, a tap on Delete all downloads brings a glass alert, and after Delete the used space reads zero and the row is gone*

An agent with the skill wrote this page. It compiled, and a widget test then found a color it had not resolved.

```dart
import 'package:apple_liquid_glass/apple_liquid_glass.dart';
import 'package:flutter/widgets.dart';

class const DownloadsPage({super.key}) extends StatefulWidget {
  @override
  State<DownloadsPage> createState() => _DownloadsPageState();
}

class _DownloadsPageState() extends State<DownloadsPage> {
  var _onlyOnWifi = true;
  var _keep = 5;
  var _megabytes = 840;

  Future<void> _clear() async {
    final chosen = await showGlassAlert(
      context: context,
      title: const Text('Delete all downloads?'),
      message: Text('This frees $_megabytes MB. Episodes stay in your list.'),
      actions: const [
        GlassAlertAction.cancel(child: Text('Cancel')),
        GlassAlertAction.destructive(child: Text('Delete')),
      ],
    );
    if (!mounted || !(chosen?.isDestructive ?? false)) return;
    setState(() => _megabytes = 0);
  }

  @override
  Widget build(BuildContext context) => GlassPageScaffold(
    backgroundColor: GlassColors.systemGroupedBackground,
    navigationBar: const GlassNavigationBar(largeTitle: Text('Downloads')),
    child: GlassContentScroll(
      child: ListView(
        children: [
          GlassListSection(
            footer: const Text('Older episodes are deleted by themselves.'),
            children: [
              GlassListRow(
                title: const Text('Only on Wi-Fi'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassSwitch(
                      value: _onlyOnWifi,
                      onChanged: (on) => setState(() => _onlyOnWifi = on),
                    ),
                  ),
                ],
              ),
              GlassListRow(
                title: Text('Keep $_keep episodes'),
                accessories: [
                  GlassListAccessory.custom(
                    GlassStepper(
                      value: _keep.toDouble(),
                      min: 1,
                      max: 20,
                      semanticLabel: 'Episodes to keep',
                      onChanged: (value) =>
                          setState(() => _keep = value.round()),
                    ),
                  ),
                ],
              ),
            ],
          ),
          GlassListSection(
            children: [
              GlassListRow(
                title: const Text('Used'),
                detail: Text('$_megabytes MB'),
              ),
              if (_megabytes > 0)
                GlassListRow(
                  title: Text(
                    'Delete all downloads',
                    style: TextStyle(
                      color: GlassDynamicColor.resolve(
                        GlassColors.systemRed,
                        context,
                      ),
                    ),
                  ),
                  onPressed: _clear,
                ),
            ],
          ),
        ],
      ),
    ),
  );
}
```

A model that learned Flutter before this package existed guesses its API, and guesses wrong. Two
things fix that, and both come with the package: skills that go into your project, and a command that
prints this documentation in a terminal, for the version you have installed.

## Install the skills

A skill is a Markdown file an agent opens when a task matches its description. The packages carry
their own, so what the agent reads always belongs to the version in your `pubspec.lock`. Run this in
your app's root:

**Claude Code**

```sh
dart run skills@ get --agent claude --all
```

They land in `.claude/skills/`.

**Codex**

```sh
dart run skills@ get --agent codex --all
```

They land in `.agents/skills/`.

**Cursor**

```sh
dart run skills@ get --agent cursor --all
```

They land in `.cursor/skills/`.

**Another one**

```sh
dart run skills@ get --agent copilot --all
```

`copilot`, `cline` and `opencode` have folders of their own. `antigravity` and `generic` write to
`.agents/skills/`, which many agents read.

`dart run skills@` runs the newest [`skills`](https://pub.dev/packages/skills) tool from pub.dev
without adding it to your project. It looks through the packages your `pubspec.yaml` names and copies
the skills it finds. Commit the folder, and `.config/dart_skills` where the tool keeps its list, so
the whole team and your CI agents have them. After an upgrade of the packages run the same line
again: it updates what is there.

| Skill | The agent opens it for |
| --- | --- |
| `apple-liquid-glass-app` | Screens, bars, sheets, theming, a control of your own |
| `apple-liquid-glass-motion` | Springs, gestures and transitions you write yourself |
| `apple-liquid-glass-test-widget-tests` | Widget tests and goldens. Needs `apple_liquid_glass_test` in your project |
| `liquid-glass-renderer-glass` | Glass without the widgets, and glass that draws as fake glass |
| `liquid-glass-renderer-performance` | A screen that drops frames |
| `liquid-glass-renderer-upgrade` | Moving from `1.0.0-dev.2` or `dev.3` of the renderer to the beta |

The three of the renderer come only when `liquid_glass_renderer` stands under your own
`dependencies`. An override alone, or the widgets bringing it along, does not count.

## Ask the docs in a terminal

`apple_liquid_glass` carries every page of this site as Markdown, the renderer's included, and a
command that finds and prints them. It works offline. The skills tell an agent to look a widget up
there before it uses it, and nothing keeps you from asking yourself:

```sh
dart run apple_liquid_glass:docs search "ask before a sheet closes"
dart run apple_liquid_glass:docs show widgets/sheet
dart run apple_liquid_glass:docs show widgets/sheet#ask-before-it-closes
dart run apple_liquid_glass:docs api GlassSheetDetent
```

- **`search`** names the pages and sections that say most about your words, and the classes and functions
  that do.
- **`show`** prints a page or one section of it. A long page prints its beginning and the names of its
  sections, and `--all` prints the whole of it.
- **`api`** prints a class or function with its import, its documentation and its signatures, or one
  member of it: `api GlassSwitch.onChanged`. It reads them from the source files in your pub cache, so it
  can't name a parameter your version does not have. `--short` leaves the documentation out. For a name
  that does not exist it lists those that come close.
- **`list`** prints the names of all pages.

The first run in a project takes up to half a minute, because Dart compiles the package's shaders before it
runs anything of it. After that an answer takes a second.

## Point it at this site

An app that uses `liquid_glass_renderer` alone has no such command, and a model in a chat has no terminal.
For them every page here also exists as plain Markdown:

| Address | What is there |
| --- | --- |
| [`/llms.txt`](https://tembeon.github.io/flutter_liquid_glass/llms.txt) | A table of contents: each page with a line about it |
| [`/llms-full.txt`](https://tembeon.github.io/flutter_liquid_glass/llms-full.txt) | Every page in one file |
| [`/llms-api.txt`](https://tembeon.github.io/flutter_liquid_glass/llms-api.txt) | Every public name with its signature |
| Any page, plus `index.md` | That page: [this one](https://tembeon.github.io/flutter_liquid_glass/guide/agents/index.md), for example |
| `/api/<package>/<name>.json` | A class or function and each of its members, with a signature and a sentence: `GlassSwitch` |

`llms.txt` is the one to hand over. An agent reads the list and fetches the pages it needs, while
`llms-full.txt` fills a good part of a context window with things the task has no use for.

## Say it in every session

An agent opens a skill when it thinks a task calls for it. A few lines in the file it reads at the start
of every session make sure, `CLAUDE.md` for Claude Code and `AGENTS.md` for Codex and Cursor:

CLAUDE.md or AGENTS.md:

```md
The UI is built with apple_liquid_glass (iOS 27 Liquid Glass for Flutter).
- Use its widgets, not Material or Cupertino ones.
- Before you use a widget for the first time, read its page:
  `dart run apple_liquid_glass:docs show widgets/switch`,
  or `... search "what you need"`.
- If a name does not exist, do not guess another:
  `dart run apple_liquid_glass:docs api GlassSwitch`.
```

For an agent without a terminal, put the address of [`llms.txt`](https://tembeon.github.io/flutter_liquid_glass/llms.txt) there instead.

## Ask for what it can check

An agent does better when it can see that it was wrong. Ask it to run these before it is done:

- **`dart analyze`** finds names and parameters that do not exist.
- **A widget test** with [`apple_liquid_glass_test`](testing/overview) finds what compiles and does not
  work, like the color in the page above. `tester.toggleGlassSwitch` and its kin press a control the
  way a user does and wait until its motion rests, so the agent does not have to guess how many
  frames to pump.
- **A debug run** prints which control makes its page rebuild in every frame of a drag, an easy
  mistake to make and hard to see in a review. `debugWarnWastedFrames` turns that warning off.
