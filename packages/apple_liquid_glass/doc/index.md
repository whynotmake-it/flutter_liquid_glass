# apple_liquid_glass

The documentation of apple_liquid_glass, of the liquid_glass_renderer under it and of
apple_liquid_glass_test. `dart run apple_liquid_glass:docs` searches and shows it.

## Guide: Start

- [guide/overview](pages/guide/overview.md): Overview. What the packages are, how they stack, which part to use for what, and what your app needs to draw liquid glass.
- [guide/install](pages/guide/install.md): Install. Add the packages, turn on Flutter GPU for each platform you ship, and load the shaders before the first frame.
- [guide/first-app](pages/guide/first-app.md): Your first app. Build a small app for a greenhouse in six steps, from one page to tabs, switches, a sheet and a theme of its own.
- [guide/platforms](pages/guide/platforms.md): Platforms. What each platform draws, what it needs, which system settings reach the glass there, and what happens where something is missing.
- [guide/existing-app](pages/guide/existing-app.md): In an app you already have. Put a GlassScope into a MaterialApp, a CupertinoApp or a router, then move to glass one page or one control at a time.
- [guide/from-cupertino](pages/guide/from-cupertino.md): Coming from Cupertino. The widgets of Flutter's Cupertino library, the glass widget that takes the place of each, and what changes when you swap them.
- [guide/agents](pages/guide/agents.md): Working with AI agents. The skills the packages ship for Claude Code, Codex, Cursor and others, a command that prints these docs in a terminal, and this site as plain text for any model.

## Guide: Foundations

- [guide/scope](pages/guide/scope.md): GlassScope. The one widget an app puts above its navigator. It holds the theme, the renderer and the settings your app overrides, and reads from the system what Flutter doesn't report.
- [guide/renderers](pages/guide/renderers.md): Renderers. Components say where glass goes and a renderer draws it. Liquid, fake and flat glass, the adaptive renderer that picks one for the device, and how it decides.
- [guide/theme](pages/guide/theme.md): Theme. One value holds the accent, the text colors, the fonts and the look of every component, and an app moves from one theme to another on a spring.
- [guide/customization](pages/guide/customization.md): Four levels of customization. Use a component as iOS draws it, restyle it, draw one part of it yourself, or take only its behavior. What each level is for, and what every component offers at it.
- [guide/colors](pages/guide/colors.md): Colors. iOS 27's system colors with a value for light, dark, Increase Contrast and raised surfaces, how to make and resolve one of your own, and why the accent turns gray under an alert.
- [guide/typography](pages/guide/typography.md): Typography. Apple's thirteen text styles, each with its own size at every text size setting, drawn with the weights, optical sizes and tracking iOS gives its system font.
- [guide/traits](pages/guide/traits.md): Traits. What the system says about how a screen should look and move, read in one call, and how to set it for an app or one part of it.
- [guide/environment](pages/guide/environment.md): Windows and size classes. How much room a page has and what takes some of it - size classes, safe areas, window buttons, a fold, the keyboard - and how to lay out for each.
- [guide/accessibility](pages/guide/accessibility.md): Accessibility. What the widgets do by themselves when someone turns on Reduce Transparency, Increase Contrast, larger text or Reduce Motion, on which platforms, and what is left to you.
- [guide/localization](pages/guide/localization.md): Localization. The widgets speak English until you give them another language. How to do that in one class, and what else changes with the locale.
- [guide/performance](pages/guide/performance.md): Keeping it fast. Find out why a page with glass drops frames, draw it flat where the phone is too slow, and build pages that stay fast.

## Guide: Glass of your own

- [glass/surface](pages/glass/surface.md): GlassSurface. One body of glass behind any widget. It is what the package's own controls are made of, and where glass of your own starts.
- [glass/containers](pages/glass/containers.md): Containers and islands. Pieces of glass that know each other. They fuse when they come close, grow out of one another, split in two and reshape from a button into a panel.
- [glass/outlines](pages/glass/outlines.md): Outlines. The edge of a piece of glass. Capsules, corners that sit inside other corners, and any path you can draw, for glass that isn't a rounded box.
- [glass/touch](pages/glass/touch.md): Touch: glow and highlight. How glass answers a finger, a pointer and the keyboard. The light under a fingertip, the lift of a press, the focus ring, and how close a tap has to land.
- [glass/content](pages/glass/content.md): Content on glass. Text, icons and fills that stay readable on glass and let it show through. Colors for tinted glass, cells that shift the glass under them, and what a presentation of your own has to reset.
- [glass/lenses](pages/glass/lenses.md): Lenses and magnifiers. Glass that lifts off what it covers and bends it. The lens under a selection, the thumbs of a switch and a slider, and a loupe that magnifies the page.
- [glass/custom-renderer](pages/glass/custom-renderer.md): A renderer of your own. Every surface in the package is drawn by a renderer you can replace. Change one detail of the glass across an app, or draw every control in a style that isn't glass at all.

## Guide: Testing

- [testing/overview](pages/testing/overview.md): Testing an app. Drive a screen the way a finger does, wait until its springs rest, and check what a user would see.
- [testing/goldens](pages/testing/goldens.md): Goldens. Compare a screen with a picture of it, with the glass that lies over the page in the picture.
- [testing/accessibility](pages/testing/accessibility.md): Every setting, every window. Run one test under every text size, trait and window a user may have, and under the keyboard.
- [testing/motion](pages/testing/motion.md): Motion under test. Wait for springs, stop them half way, run them on a clock of your own, and hold what a frame costs.

## Widgets: Controls

- [widgets/button](pages/widgets/button.md): Button. Runs an action. A glass body that lifts toward the finger, leans after it and glows under it, in eight kinds from clear glass to plain text.
- [widgets/switch](pages/widgets/switch.md): Switch. Turns one setting on or off. The thumb lifts into a glass lens while a finger holds it, and can be dragged across.
- [widgets/slider](pages/widgets/slider.md): Slider. Sets a value by dragging a thumb along a track. The thumb lifts into a glass lens under a finger, glides on when you let go, and can stop at ticks.
- [widgets/stepper](pages/widgets/stepper.md): Stepper. Raises or lowers a number by one step. Holding a sign repeats the step, and the longer it is held the faster it goes.
- [widgets/segmented-control](pages/widgets/segmented-control.md): Segmented control. One choice out of a few, side by side. A lens lies over the selected segment, and a finger can pick it up and carry it to another.
- [widgets/page-control](pages/widgets/page-control.md): Page control. A row of dots that says how many pages there are and which one shows. A tap turns one page, and a finger that rests on it scrubs through all of them.
- [widgets/picker](pages/widgets/picker.md): Picker. Wheels of rows side by side, each turned by a finger until the row you want stands in the band.
- [widgets/date-picker](pages/widgets/date-picker.md): Date and time pickers. A calendar for a day, wheels for a time, a duration or a month, and a compact label that opens them over the page.
- [widgets/progress](pages/widgets/progress.md): Progress and activity. A bar for a task that knows how far it has come, and turning spokes for one that doesn't.
- [widgets/badge](pages/widgets/badge.md): Badge. A small red mark that says something is waiting, as a count, a short text or a dot.

## Widgets: Text

- [widgets/text-field](pages/widgets/text-field.md): Text field. Takes a line of text or a few. A finger held on the text raises a glass loupe over the cursor.
- [widgets/text-view](pages/widgets/text-view.md): Text view. Text of any length in a box of a fixed height, scrolling inside it.
- [widgets/search-field](pages/widgets/search-field.md): Search field. A glass capsule for a query. It stands alone, or in a navigation bar, a toolbar or a tab bar that opens around it.
- [widgets/edit-menu](pages/widgets/edit-menu.md): Edit menu and loupe. What selecting text brings up. Handles and a glass loupe under a finger, and the platform's own menu to cut, copy and paste.

## Widgets: Lists

- [widgets/list](pages/widgets/list.md): List. Sections of rows on rounded cards, in full width or plain, from a settings page to a library of thousands of rows.
- [widgets/list-editing](pages/widgets/list-editing.md): Editing, moving and selecting rows. An editing mode for lists. Rows show a minus, a plus, a ring to select or a grip to drag, and move as the data changes.
- [widgets/swipe-actions](pages/widgets/swipe-actions.md): Swipe actions. Buttons behind a row that a sideways swipe uncovers. A longer swipe runs the first one.
- [widgets/section-index](pages/widgets/section-index.md): Section index. The strip of letters at the edge of a long list. A touch jumps to a section and a slide runs through them, with a tick for each.
- [widgets/refresh](pages/widgets/refresh.md): Pull to refresh. The spinner a pull uncovers above a list. Eight ticks appear under the finger, turn while your future runs, and the content closes over them.
- [widgets/scroll-indicator](pages/widgets/scroll-indicator.md): Scroll indicator. The thin bar that shows where you are in a page. It appears while content scrolls, and a finger that holds it drags the page along.

## Widgets: Bars and pages

- [widgets/page-scaffold](pages/widgets/page-scaffold.md): Page scaffold. Lays a page out between its navigation bar and its toolbar, follows the scroll, and keeps content clear of bars and keyboard.
- [widgets/navigation-bar](pages/widgets/navigation-bar.md): Navigation bar. The bar at the top of a page. Its title can be large and fold as the page scrolls, and its buttons share capsules of glass that change shape from page to page.
- [widgets/toolbar](pages/widgets/toolbar.md): Toolbar. Glass capsules at the bottom of a page, for what the page can do now. They change shape as the page changes what it offers, and one of them can be a search field.
- [widgets/bar-items](pages/widgets/bar-items.md): Bar items. The buttons, menus, spacers and custom controls that go into a navigation bar or a toolbar, and the rules by which they share glass.
- [widgets/tab-bar](pages/widgets/tab-bar.md): Tab bar. Two to five tabs on a floating bar of glass. A finger lifts the lens off the selected tab and slides it over the others.
- [widgets/tab-scaffold](pages/widgets/tab-scaffold.md): Tabs and sidebar. The frame of an app with tabs. A tab bar on a phone, a sidebar in a wide window, and each tab keeps its own stack of pages through both.
- [widgets/floating-tab-bar](pages/widgets/floating-tab-bar.md): Floating tab bar. Floats a tab bar over pages your app keeps itself, such as a page view or a router's shell. It also floats a bar you built.
- [widgets/safe-area-bar](pages/widgets/safe-area-bar.md): Bars of your own. Puts a row of your own under a navigation bar, above a toolbar or on the keyboard. The content keeps clear of it and scrolls under it like under the page's own bars.
- [widgets/scroll-edge](pages/widgets/scroll-edge.md): Scroll edge effects. The soft and the hard band that keep a bar readable while content scrolls under it. A page picks one by itself, and you can choose another, turn it off or draw your own.
- [widgets/page-route](pages/widgets/page-route.md): Page transitions. Pushes pages that slide in under one shared bar, follow a finger back, or zoom out of the card that opened them.
- [widgets/page-view](pages/widgets/page-view.md): Page view. Pages you swipe through one at a time, with a page control along the bottom edge that follows them and turns them.
- [widgets/split-view](pages/widgets/split-view.md): Split view. A sidebar beside its content, each with bars of its own, that turns into one stack of pages where the window gets narrow.
- [widgets/arrangement](pages/widgets/arrangement.md): Arrangements and panes. Lays two children side by side, stacked, one alone or one over the other, by the size of the window, and gives each the safe area of its own part.

## Widgets: Presentations

- [widgets/menu](pages/widgets/menu.md): Menu. A list of actions that grows out of the control that opens it. A finger can open it, slide to an item and choose it in one movement.
- [widgets/context-menu](pages/widgets/context-menu.md): Context menu. A menu for something on the page, opened by holding it. The held view lifts, the page dims, and the menu grows beside it.
- [widgets/pop-up-button](pages/widgets/pop-up-button.md): Pop-up button. Shows the chosen one of a few options and lets people change it in a menu that grows out of the button.
- [widgets/alert](pages/widgets/alert.md): Alert and action sheet. An alert stops the app with a question that needs an answer. An action sheet springs from a button and offers what to do with one thing.
- [widgets/sheet](pages/widgets/sheet.md): Sheet. A panel of glass that slides up over the page, rests at the heights you choose and follows the finger between them. Use it for a side task that keeps the page in sight, such as picking a place on a map.
- [widgets/popover](pages/widgets/popover.md): Popover. A bubble of glass that points at what it is about. Reach for it to show details or a few controls beside a button, without leaving the page.
- [widgets/full-screen](pages/widgets/full-screen.md): Full-screen presentation. Covers the whole window with a page of its own, bars and tabs included. For a task that needs all the room, such as a camera, a photo or a boarding pass.
- [widgets/toast](pages/widgets/toast.md): Toast. A short notice that drops in at the top, says one thing, offers one action and leaves on its own.
- [widgets/tooltip](pages/widgets/tooltip.md): Tooltip. Names what a mouse rests on, with the keys that do the same, and names it for screen readers too.

## Widgets: Behavior without a look

- [widgets/raw](pages/widgets/raw.md): Raw controls. Every control's touch, keys, motion, haptics and semantics without a single pixel. You draw the rest.
- [widgets/raw-source](pages/widgets/raw-source.md): Growing out of a control. Lets a menu, a sheet or a page grow out of a control of your own, out of its shape, its tint and its icon.

## Motion: Values that move

- [motion/overview](pages/motion/overview.md): Motion overview. Animations that people can interrupt. A value keeps its place and its speed when you send it somewhere else, with no controller to create, restart or dispose.
- [motion/springs](pages/motion/springs.md): Springs and curves. Describe a movement by how long it feels and how much it bounces, or by a curve, keyframes or physics of your own.
- [motion/values](pages/motion/values.md): MotionValue. A number, an offset, a color or a type of your own that travels to its target and can be sent elsewhere at any moment.
- [motion/clock](pages/motion/clock.md): The clock. One clock steps every value of the app before the frame is built, and sleeps when nothing moves.
- [motion/reduce-motion](pages/motion/reduce-motion.md): Reduce Motion. What grows calmer by itself when a person asks for less motion, and how to give your own movement a calmer version.

## Motion: Widgets that move

- [motion/transitions](pages/motion/transitions.md): Transitions. Move, scale, turn, fade and blur a widget from motion values, with no build, layout or repaint while it moves.
- [motion/layout](pages/motion/layout.md): Layouts that animate. Change a layout with setState inside withSpring, and every child slides to its new place, comes in or goes out.
- [motion/matched](pages/motion/matched.md): Matched geometry. Give two widgets the same id and the one that appears flies in from where the other one was, across lists, pages and overlays.
- [motion/text-and-symbols](pages/motion/text-and-symbols.md): Text, numbers and symbols. Numbers that roll digit by digit, content that swaps in place, type that changes its weight, and icons that move.
- [motion/scroll](pages/motion/scroll.md): Moving with a scroll. Read a scroll view as a motion, so headers, backgrounds and bars follow the content in the frame it moves in.

## Motion: Fingers

- [motion/input](pages/motion/input.md): Input regions. InputRegion turns touches, the mouse, keys and screen reader actions into the input of the gestures you give it, and settles which one gets the finger.
- [motion/gestures](pages/motion/gestures.md): Presses, drags and holds. The gestures an input region runs, from a tap to a drag that starts on a button, with what each one waits for and when it lets go.
- [motion/follow](pages/motion/follow.md): Velocity, projection and follow. Follow a finger, resist past an end, and work out from the speed of a release where the thing you let go should land.
- [motion/keyboard](pages/motion/keyboard.md): Keys, commands and zones. The keys a control answers without extra code, how arrows move among the parts of one control, and how a page gets keys of its own.
- [motion/haptics](pages/motion/haptics.md): Haptics. Play a tick, an impact or a notification for what a finger does, turn it off for a part of the app, and check it in a test.
- [motion/own-control](pages/motion/own-control.md): Build a control. A volume knob from nothing, one step at a time, with a finger, a spring, keys, screen readers, haptics and a test.

## Motion: Presentations

- [motion/presentations](pages/motion/presentations.md): Presentations of your own. Show a card, a menu or a bar over the page on a motion you write, with the dim, focus, Back and dismissal of the library's own.
- [motion/motions](pages/motion/motions.md): Motions of many parts. Put the values of one movement in a class, schedule what follows, scrub it with a finger, and know when it is at rest.

## Motion: Measured laws

- [motion/laws](pages/motion/laws.md): The laws of iOS motion. Take the motion of the library's switch, sheet or menu without the widget, and run it in one of your own.
- [motion/laws-controls](pages/motion/laws-controls.md): Controls and lenses. The laws of what sits under a finger: how glass is pressed, thumbs slide, selections travel, rows move and spinners turn, with their measured numbers.
- [motion/laws-bars](pages/motion/laws-bars.md): Bars, islands and pages. The laws of what stands around the content: which buttons of a bar stay, how a tab bar gives way to a scroll, how glass islands grow out of each other and how a page is thrown back.
- [motion/laws-presentations](pages/motion/laws-presentations.md): Menus, sheets and alerts. The laws of what comes over a page: a sheet that follows a finger and picks its height, a button that melts into a menu, a popover that finds its side, and the timing of alerts and full-screen pages.

## Renderer: Glass in a widget tree

- [renderer/overview](pages/renderer/overview.md): Overview. liquid_glass_renderer draws the glass under every widget of this site. Use it alone when you want the material and bring your own controls.
- [renderer/lab](pages/renderer/lab.md): Glass lab. Every setting of the glass, live, and the Dart that draws it.
- [renderer/layers](pages/renderer/layers.md): Layers and shapes of glass. A LiquidGlassLayer decides what glass looks like, the LiquidGlass shapes on it decide where it is. How to nest them, stack them and clip what lies on them.
- [renderer/settings](pages/renderer/settings.md): Kinds of glass. The glass of iOS 27, the lenses it lifts out of a control, and glass of your own numbers, all as one value you give a layer.
- [renderer/blending](pages/renderer/blending.md): Blending. Shapes in a LiquidGlassBlendGroup reach for each other and join like drops of water once they are close enough.
- [renderer/outlines](pages/renderer/outlines.md): Outlines of any form. Glass in the shape of any path, with holes and corners, and outlines you compute yourself for glass that changes form every frame.

## Renderer: What glass looks like

- [renderer/color](pages/renderer/color.md): Tint and color. Give a shape its own tint, choose the face glass wears, and set how it colors the page and lights its rim.
- [renderer/refraction](pages/renderer/refraction.md): Refraction and lenses. What the edge of the glass does to the page under it, value by value, and how to bend the content on top the same way.
- [renderer/light](pages/renderer/light.md): Glow and shadow. A glow follows the finger inside the glass, and shadows lift it off the page.
- [renderer/theme](pages/renderer/theme.md): Following the system. LiquidGlassTheme tells glass what the system asks for - light or dark, the glass slider, more contrast, less transparency - and when to draw fake glass.
- [renderer/fake-glass](pages/renderer/fake-glass.md): Fake glass. A blurred, tinted card with the rim of real glass and no refraction. It stands in where full glass can't draw, and you choose where else.
- [renderer/live](pages/renderer/live.md): Glass that moves. Move, stretch, tint and fade glass by writing a value every frame. No widget rebuilds and nothing lays out again.
- [renderer/backdrop-filters](pages/renderer/backdrop-filters.md): Backdrop filters. Frost, recolor or bend what lies under a widget, with a blur, a color matrix or a shader of your own. It draws from copies of the page, as glass does.

## Renderer: What glass costs

- [renderer/composer](pages/renderer/composer.md): The composer. Draws glass from copies of the page, so that no frame has to stop and read the screen. It is off by default, and one line turns it on.
- [renderer/frame-report](pages/renderer/frame-report.md): Frame reports. What the glass of a frame read, where from, why, and how many pixels it took. For finding out which glass on a screen is expensive.
- [renderer/performance](pages/renderer/performance.md): Performance. What a frame of glass costs, what makes it cheap, and how to see the difference on your own screen.
- [renderer/upgrading](pages/renderer/upgrading.md): Upgrading. How to bring an app from 1.0.0-dev.2 or dev.3 to the beta. What dart fix does, what it leaves to you, and what looks different after.

## How it works: Under the glass

- [inside/frame](pages/inside/frame.md): One frame of glass. Eight milliseconds in the life of a glass bar, in order. What the renderer knows at each moment, and the one gap in Flutter's frame where glass can be decided.
- [inside/shape](pages/inside/shape.md): From a shape to a distance. Every effect at the edge of glass starts from one number per pixel. How the renderer works that number out, fuses shapes with it and avoids storing most of it.
- [inside/shader](pages/inside/shader.md): Inside the shader. The path of one pixel through the glass shader. Where it looks, what it does to the color it finds, how the rim is lit, and what a phone's GPU allows.
- [inside/look](pages/inside/look.md): The look and its laws. A menu and a button wear the same glass and look different. How a look works out from a size, which numbers it sets, and why no shape may ask its neighbors.
- [inside/composer](pages/inside/composer.md): Reading what lies behind. Why a look at the backdrop is the most expensive thing glass does, and how the renderer replaces it with small copies, shares them and plans it all in one function.
- [inside/fake-glass](pages/inside/fake-glass.md): How fake glass is drawn. On the web no shader of yours may see what lies behind a widget. How much of the glass can be drawn anyway, with a blur, twenty numbers and some paint.

## How it works: Under the widgets

- [inside/motion](pages/inside/motion.md): How motion runs. A spring here isn't pushed along frame by frame. It is a formula you can ask about any moment, and most of what's good about the motion follows from that.
- [inside/widgets](pages/inside/widgets.md): How a control is put together. A switch taken apart into three pieces that hardly know each other. What each one knows, and what the split makes possible.
- [inside/measured](pages/inside/measured.md): Measured on an iPhone. How a movement in iOS becomes numbers, then a few lines of Dart, then a test that plays the recording back. With the ways it can go wrong.
- [inside/architecture](pages/inside/architecture.md): Libraries and layers. What is in each package, which way the imports run, and the tests that keep it so.
- [inside/docs](pages/inside/docs.md): How this site stays true. What the site reads from the code, what it compiles, and what makes its check fail.

## Gallery: Small apps

- [gallery/now-playing](pages/gallery/now-playing.md): Now playing. A music app in one file. The mini player opens into a full screen by zoom, and the play button takes the color of the artwork.
- [gallery/map-sheet](pages/gallery/map-sheet.md): Map and places. A map under a sheet that rests as a search field, opens to a list of places and carries the map's buttons along.
- [gallery/camera](pages/gallery/camera.md): Camera. A camera's screen in one file, with a zoom wheel on a raw slider, a mode selector whose lens slides, and a shutter that turns into a recording.
- [gallery/chat](pages/gallery/chat.md): Chat. A conversation in one file, with a composer that grows, an attachment menu out of the plus and reactions on a held bubble.
- [gallery/photo-editor](pages/gallery/photo-editor.md): Photo editor. A photo, four adjustments on one ruler, and a glass lens you drag over the picture to see how it was.
- [gallery/weather](pages/gallery/weather.md): Weather. A weather page over a photo of the sky, with panels that fold under their titles and a lens that scrubs through the day.
- [gallery/timer](pages/gallery/timer.md): Timer. A kitchen timer with a ring of glass to dial the minutes on, rolling digits, and a card that shrinks to a pill when the time runs.
- [gallery/reader](pages/gallery/reader.md): Reader. A book page whose glass at the foot is a bar, a pill, a panel of text settings or a row of inks, whichever the reader needs.
- [gallery/trips](pages/gallery/trips.md): Trips on an iPad. A travel app for a wide window, with a sidebar, cards that zoom into a full page, and an inspector that slides in beside the photo.
- [gallery/greenhouse](pages/gallery/greenhouse.md): Greenhouse. One screen of the example app where a leaf, a pour and a sky are controls, made from the same parts as the stock ones.

## Gallery: Looks of your own

- [gallery/water-button](pages/gallery/water-button.md): Water button. A glass button that holds water up to a level you set, and ripples only while the level moves.
- [gallery/hold-button](pages/gallery/hold-button.md): Hold to confirm. A round glass button whose ring fills while a finger holds it, and which acts only once the ring is full.
- [gallery/lamp-switch](pages/gallery/lamp-switch.md): Lamp switch. A switch with no thumb and no track, an orb of glass whose bulb lights up and throws a halo as it turns on.
- [gallery/sky-track](pages/gallery/sky-track.md): Sky track. A switch whose track is a sky, stars while it is off, the sun up while it is on, and dusk in between.
- [gallery/day-track](pages/gallery/day-track.md): Day track. A segmented control over the sky of the chosen hour, which turns from dawn to night as you drag the lens.
- [gallery/mode-selector](pages/gallery/mode-selector.md): Mode selector. Tall tiles of an icon over a name, and a lens that lifts off in one mode's color and lands in the next one's.
- [gallery/drop-stepper](pages/gallery/drop-stepper.md): Drop stepper. A stepper of three drops of glass, where the held key swells and runs into the count between them.
- [gallery/leaf-dots](pages/gallery/leaf-dots.md): Leaf dots. A page control whose dots are buds, with the current page's bud open into a green leaf.
- [gallery/sky-wheel](pages/gallery/sky-wheel.md): Sky wheel. An hour picker where every row wears the sky of its hour, under a lens of clear glass.
- [gallery/moon-day](pages/gallery/moon-day.md): Moon calendar. A date picker with the moon of each night over its day, for gardeners who sow by it.
- [gallery/water-tube](pages/gallery/water-tube.md): Water tube. A progress view as a tube of clear glass that fills with water, whose front swells while it runs.
- [gallery/breathing-leaves](pages/gallery/breathing-leaves.md): Breathing leaves. An activity indicator of three leaves that swell one after another, inside a button that is thinking.
- [gallery/ink-field](pages/gallery/ink-field.md): Ink field. A text field on a line of ink that runs out from its middle on focus, while the label climbs out of the way.
- [gallery/drop-search](pages/gallery/drop-search.md): Drop search. A search field with its magnifier in a drop of its own, which runs into the field while you type and parts from it when you are done.
- [gallery/rain-row](pages/gallery/rain-row.md): Rain row. A list row that fills with water for as long as a finger holds it, and drains when the finger leaves.
- [gallery/sprout-refresh](pages/gallery/sprout-refresh.md): Sprout refresh. Pull to refresh, where the pull grows a sprout out of the soil. It sways until the new data is in.
- [gallery/bloom-item](pages/gallery/bloom-item.md): Blooming bar item. Petals open behind the glyph of a toolbar button while a finger holds it, and stay open while the item is selected.
- [gallery/season-bar](pages/gallery/season-bar.md): Season tab bar. A tab bar whose lens takes the color of the season under it, and blends from one to the next as you drag.
- [gallery/leaf-menu](pages/gallery/leaf-menu.md): Leaf menu. A menu whose highlight is a leaf that slides from row to row, over glyphs that sit on round seeds.
- [gallery/wilting-alert](pages/gallery/wilting-alert.md): Wilting alert. An alert with a potted sprout over the question, which wilts while you read it.
- [gallery/pond-sheet](pages/gallery/pond-sheet.md): Pond sheet. A glass sheet with water at its foot. The waves run as you drag it, and the handle is a leaf that turns over from detent to detent.
- [gallery/draining-toast](pages/gallery/draining-toast.md): Draining toast. A toast whose color runs out from the right as the time to take the action back does.
- [gallery/plant-tag](pages/gallery/plant-tag.md): Plant tag. A tooltip as the wooden tag of a plant, its point toward the thing it names. No glass anywhere.
- [gallery/pulled-drop](pages/gallery/pulled-drop.md): Pulled drop. Two drops of glass that share a neck until a finger pulls one off the other.
- [gallery/water-island](pages/gallery/water-island.md): Water island. One island of glass that opens into a minute timer with its own buttons, and closes into a running state.
- [gallery/seed-packets](pages/gallery/seed-packets.md): Seed packets. A reorderable list of paper packets. The one you hold tilts, swells and throws a longer shadow.

## Gallery: Glass in motion

- [gallery/lava-lamp](pages/gallery/lava-lamp.md): Lava lamp. Nine drops of glass that warm at the bottom, rise, cool and sink, and run into each other on the way. A finger stirs them.
- [gallery/pads](pages/gallery/pads.md): Glass pads. Sixteen glass pads for as many fingers as you have. Each sinks, fills with color and sends a ring over the floor under the others.
- [gallery/tag-cloud](pages/gallery/tag-cloud.md): Tag cloud. Tap a tag and it moves to the front, while every other tag slides to its new place in the wrap.
- [gallery/grid-to-list](pages/gallery/grid-to-list.md): Grid to list. Six glass tiles that stretch from a grid into rows and back. The glass itself changes shape, with nothing laid out on the way.
- [gallery/notes](pages/gallery/notes.md): Notes that swipe. Notes that open, swipe away and come in new in a list. The rows below and the card behind them follow on the same spring.
- [gallery/knob](pages/gallery/knob.md): A knob on a rubber band. A glass knob on a rubber band, written from nothing, and a replay that plays your own touch back in slow motion.
- [gallery/peek](pages/gallery/peek.md): Peek and reactions. A card that grows out of its button and is thrown back into it, and a bar of reactions that opens under a finger that never lifts.
