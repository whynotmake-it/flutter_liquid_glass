---
title: Presentations of your own
names: DismissPolicy, DismissTrigger, InheritedThemeChain, PredictiveBack, Presentation, PresentationContext, PresentationEnvironment, PresentationHandle, PresentationLevel, PresentationPageRoute, PresentationPortal, PresentationPortalController, PresentationRoute, PresentationRouteMixin, Presented, PresentedProgress, RenderLastPresented, showPresentation
---

# Presentations of your own

Show a card, a menu or a bar over the page on a motion you write, with the dim, focus, Back and dismissal of the library's own.

*Recording: A glass button reads Lake path. A tap grows it into a card with a photo while the page behind goes darker. A finger pulls the card down against a growing resistance, lets go, and it shrinks back into the button.*

```dart
void _show() => showPresentation<void>(
  context,
  PresentationRoute(
    presentation: Presentation<void, CardMotion>(
      source: _source,
      motion: (environment) => CardMotion(
        Alignment.center.inscribe(
          Size(math.min(environment.bounds.width - 40, 330), 300),
          Offset.zero & environment.bounds,
        ),
        clock: environment.clock,
      ),
      dim: (motion) => 0.3 * motion.shown.progress.clamp(0.0, 1.0),
      builder: (context, motion) => ParkCard(motion),
      semanticsLabel: 'Lake path',
      barrierLabel: 'Close',
    ),
  ),
);
```

Look at [`showGlassSheet`](widgets/sheet), [`showGlassAlert`](widgets/alert) and
[`GlassMenu`](widgets/menu) first. This page is for the thing that is none of them.

You write two classes. A motion says how it comes and goes, and a widget draws it. A `Presentation` ties
them together and brings the rest: the dimmed page, a barrier, focus, Escape, Back, and what a screen
reader needs.

## The motion

The motion of a presentation is a [`Motion`](motion/motions) with the `Presented` mixin, which asks for
three things:

```dart
final class HintMotion({super.clock}) extends Motion with Presented {
  late final shown = own(Presence(openAnimation: Spring.smooth));

  @override
  PresenceStatus get presence => shown.status;

  @override
  void open(double t) {
    advance(t);
    shown.open(t);
  }

  @override
  bool leave(double t) {
    advance(t);
    shown.leave(t);
    return true;
  }
}
```

`Presented.open` may come again while the thing is on its way out, and then it turns around where it is.
Return false from `Presented.leave` if nothing shows, and the presentation ends at once. It is removed when
`presence` is `PresenceStatus.hidden`.

If all you need is one number that goes up and down, extend `PresentedProgress`. It writes the three for
you and follows Android's back gesture:

```dart
final class HintMotion({super.clock}) extends PresentedProgress {
  this : super(openAnimation: Spring.smooth);

  double get rise => 40 * (1 - progress);
}
```

### Grow out of something

Add the `Sourced` mixin, give the `Presentation` a `MotionSource`, and wrap the button in a
`MotionSourceBox`. The motion then hears where the button is, before the first frame and whenever it moves.

`MotionSourceBox` hides the button while the card stands for it. Override `Presented.hidesSource` to keep
it in sight.

The card above does it with one `MotionRect` from the button's rect to its own:

```dart
@override
void sourceMoved(double t, SourceGeometry? geometry) {
  if (geometry == null) return;
  if (_home == null) _frame.snap(t, geometry.rect);
  _home = geometry.rect;
}
```

The rect is in the coordinates of the screen. `SourceGeometry.borderRadius` has the corners, as you gave them to
the `MotionSourceBox`. The geometry is null once the source has left the tree, and the card then needs another way
out.

### Follow the back gesture

`PredictiveBack` adds three methods for a system back gesture that shows where it leads.
`PredictiveBack.backMoved` gets a progress from 0 to 1, and `PredictiveBack.backEnded` tells you whether
the finger let it happen and how fast it went. A route calls them. In a portal, Back closes at once.

## The presentation

- `motion`: `M Function(PresentationEnvironment environment)`. Makes the motion at the commit on the environment's clock, or hands over one on that clock the caller keeps for longer (a menu's lives with its anchor).
- `builder`: `Widget Function(BuildContext context, M motion)`. Builds the content over `motion`.
- `source`: `MotionSource?`. What the presentation grows out of, hidden while it shows.
- `dismiss`: `DismissPolicy`, by default `DismissPolicy.all`. Which user dismissals go through.
- `dim`: `double Function(M motion)?`. The opacity of the dim behind the content, 0 to 1; none when null.
- `dimColor`: `Color`, by default `const Color(0xFF000000)`. The color of the dim at opacity 1, black by default.
- `modal`: `bool Function(M motion)?`. Whether the presentation is modal now, so its barrier absorbs taps; always when null.
- `dismissResult`: `T?`. What a dismissal without a result completes with: an alert's cancel action, whose handler runs when the alert goes without a choice.
- `onVeto`: `void Function(DismissTrigger trigger)?`. Called when `dismiss` or a `PopScope` refused a dismissal.
- `onDismissed`: `void Function(T? result)?`. Called once the presentation has gone, with what it completed with, as UIKit calls a dismissal's completion: an alert runs the chosen action's handler here.
- `semanticsLabel`: `String?`. The name screen readers announce for the content.
- `barrierLabel`: `String?`. What screen readers call the barrier behind the content while the presentation is modal and an outside tap may dismiss it, such as "Dismiss menu"; the barrier then offers that dismissal and comes after the content in the reading order.
- `focusNode`: `FocusNode?`. The presentation's own node, which has the focus when nothing inside it does, so Escape reaches the presentation.
- `initialFocus`: `FocusNode?`. The node that takes the focus when the presentation opens, keyboard or not, such as the field of a sheet that asks for a name.
- `semanticsRole`: `SemanticsRole?`. What the content is to assistive technology: `SemanticsRole.dialog`, `SemanticsRole.alertDialog` or `SemanticsRole.menu` (whose children then must be menu items), set on the content's root; none when null.
- `dismissesOnScroll`: `bool`, by default `false`. Whether the presentation goes, as a menu of `RawMenuAnchor` does, when the nearest scrollable around where it was shown from starts to scroll: around a portal's anchor, or around the context a route was shown from with `showPresentation` (a route pushed otherwise has none).
- `dismissesOnOutsideTap`: `bool`, by default `false`. Whether a tap outside the content dismisses the presentation while it is not modal, as a tap outside a `RawMenuAnchor`'s menu closes it; the tap still reaches what it lands on.

The `motion` callback gets a `PresentationEnvironment` with the size to lay out in, the clock and the motion
preferences. It runs once for each time the thing is shown. Make the motion on that clock, as in
`HintMotion(clock: environment.clock)`. One made without it runs on the app's own clock, and an assertion stops
you as soon as a test or a `MotionClockScope` brings another.

`dim` and `modal` are read from the motion at every frame. While `modal` is true, a barrier takes every tap outside
the content, and Tab stays inside. Leave it out for a presentation that holds the page until it closes: the page
works again the moment it starts to leave. Give it for one the page can be used beside, as a sheet at half its
height that does not dim.

A screen reader says `semanticsLabel` when the presentation opens, and `barrierLabel` for the area around it that
closes it. Without them both stay silent, so pass strings in the reader's language.

## Show it

There are two ways up, and the touch decides between them.

`showPresentation` pushes a `PresentationRoute`. Its future completes with the result as soon as the thing starts
to leave, a `PopScope` inside is asked, and Back closes it. A route cancels the touches below, as every Flutter
route does, so it suits what a tap opens.

Write both types on the presentation you pass, the result and the motion: `Presentation<void, CardMotion>`. Left to
itself, Dart takes the motion for a plain `Presented`, and your builder can't read its values.

A `PresentationPortal` pushes nothing. The finger that opened it stays down and goes on into it:

*Recording: A finger rests on a round glass button with a heart outline. A glass bar with four icons springs up above it, the finger slides onto the star, which swells, and lifts. The bar shrinks away and the button shows the star.*

```dart
late final List<Interaction> _hold = [
  LongPressInteraction(
    duration: 0.3,
    onStart: (t) => _portal.present(),
  ).sequenced(FollowInteraction(_Finger(this))),
];

late final _bar = Presentation<void, ReactMotion>(
  motion: (environment) =>
      _open = ReactMotion(_barRect(), clock: environment.clock),
  builder: (context, motion) => ReactBar(motion),
  semanticsLabel: 'Reactions',
);
```

The hold hands its touch to a `PointerFollower` with `Interaction.sequenced`, and that one moves over the
icons. `PresentationPortalController.present` opens the bar, or brings it back if it was leaving.

| | Route | Portal |
| --- | --- | --- |
| The touch that opened it | Cancelled | Goes on |
| A `PopScope` inside | Asked | Not asked |
| A result | The future of `showPresentation` | `Presentation.onDismissed` |
| Read by a screen reader | As a page of its own | Right after the button |

The route takes the presentation and what every Flutter route takes:

- `presentation`: `Presentation<T, Presented>`. The presentation the route shows.
- `settings`: `RouteSettings?`. The settings for this route.
- `requestFocus`: `bool?`. When the route state is updated, request focus if the current route is at the top.
- `traversalEdgeBehavior`: `TraversalEdgeBehavior?`. Controls the transfer of focus beyond the first and the last items of a [`FocusScopeNode`](https://api.flutter.dev/flutter/widgets/FocusScopeNode-class.html).
- `directionalTraversalEdgeBehavior`: `TraversalEdgeBehavior?`. Controls the directional transfer of focus beyond the first and the last items of a [`FocusScopeNode`](https://api.flutter.dev/flutter/widgets/FocusScopeNode-class.html).

The portal stands in your tree, around the thing it opens from:

- `controller`: `PresentationPortalController`. Presents and dismisses.
- `presentation`: `Presentation<Object?, Presented>`. What is presented.
- `child`: `Widget`. What the portal sits on: the source of the presentation.

### Where it goes

The `level` says how far up. `PresentationLevel.window`, the default, is above every bar and tab of the app.
`PresentationLevel.page` is the nearest navigator, for something that belongs to one tab.

`PresentationContext` holds presentations inside a part of the window, such as one column of a split view.
It needs a `Navigator` of its own inside.

To present a whole page this way, extend `PresentationPageRoute` and describe its `presentation`. It counts
as a page for the navigator and its observers. `PresentationRouteMixin` brings the same dismissal and focus
to a `ModalRoute` of your own.

## Close it

Every way out has a name:

- `outsideTap`: A tap outside the content, on the barrier or on what the presentation counts as outside.
- `scroll`: A scroll of what the presentation was shown from, for a presentation that asks for it (`Presentation.dismissesOnScroll`).
- `escape`: The Escape key (`DismissIntent`).
- `back`: The back button, Android back or `Navigator.maybePop`.
- `accessibility`: A screen reader's dismiss action.
- `interaction`: A gesture of the presentation's own, such as a drag down.
- `programmatic`: Code: `Navigator.pop` or `PresentationRoute.dismiss` with no checks.

`DismissPolicy` lists the ones that work. `DismissPolicy.allButOutside` fits a form that a stray tap should
not throw away. `DismissTrigger.programmatic` always works, and asks no `PopScope` either.

Content closes its own presentation through `PresentationHandle.of`, with a result if there is one. A button that
has done its work, such as Save, is `programmatic`: a `PopScope` that guards unsaved changes must not stop it.

```dart
GlassButton(
  onPressed: () => PresentationHandle.of(
    context,
  ).dismiss(DismissTrigger.programmatic, 'saved'),
  child: const Text('Save'),
)
```

A drag that closes it passes `DismissTrigger.interaction`, which the policy and a `PopScope` may refuse. In a route
the drag calls `PresentationHandle.beginInteraction` when it starts and `PresentationHandle.endInteraction` when it
ends. A page that was covered whole is not painted at all, and this is what brings it back.

If the policy or a `PopScope` refuses, `Presentation.onVeto` hears which trigger it was. Shake the card
there, so the reader sees that the tap arrived.

## For shells you write yourself

Two tools the library's own presentations stand on:

- `RenderLastPresented` is a mixin for a render box. `RenderLastPresented.lastPresented` answers with the rect
  where the box was last painted. After a rebuild has moved the box, its flight to the new place can start
  where the reader saw it, which is how [`Matched`](motion/matched) does it.
- `InheritedThemeChain` is for a scope of your own whose value builds on the one around it, such as a text
  scale of 1.2 inside one of 1.5. A route shows its content elsewhere in the tree, and
  `InheritedThemeChain.wrap` puts each of those scopes around it again, in order.

## All names

- DismissPolicy: Which user dismissals a presentation lets through, before the content's `PopScope`s are asked.
- DismissTrigger: What asked a presentation to go.
- InheritedThemeChain: What a nested scope sets, linked to what each enclosing scope of its kind sets, so its [`InheritedTheme.wrap`](https://api.flutter.dev/flutter/widgets/InheritedTheme/wrap.html) carries every one of them into a presentation and leaves the scopes the presentation already sees live.
- PredictiveBack: A presented motion that Android's predictive back gesture drives, as a drag of the content that dismisses it does: the shell hands it the gesture's progress while the finger moves, then commits or cancels.
- Presentation: A presentation: the motion it plays and the content over it.
- PresentationContext: Marks a subtree that presentations from inside it stay within, such as an embedded device frame or a split view's column: a window presentation goes to the outermost navigator inside the context, so the context holds a [`Navigator`](https://api.flutter.dev/flutter/widgets/Navigator-class.html) of its own.
- PresentationEnvironment: Where and how big a presentation may be, read from the place it shows in when it commits.
- PresentationHandle: The content's hold on its shell: how the content of a presentation dismisses it, asks whether a dismissal would go through, shows what is below while a gesture of its own moves it, and learns that it closes.
- PresentationLevel: Where a presentation goes.
- PresentationPageRoute: A page whose motion lives in its content, such as a page that zooms out of its source.
- PresentationPortal: The overlay shell: the `presentation` shows over `child` on the overlay `PresentationContext` names for a portal, with the dismissal policy, dim, barrier, focus, Escape, Back and the screen reader's dismiss of a route, but nothing is pushed, so the touch that presented it is never cancelled: a hold that opens a context menu keeps its finger on the rows.
- PresentationPortalController: Presents and dismisses the presentation of a `PresentationPortal`.
- PresentationRoute: A presented route whose motion lives in its content: a sheet, an alert, a popover, a menu.
- PresentationRouteMixin: Lifecycle, dismissal gating, focus restoration, and predictive-back behavior shared by `PresentationRoute` and `PresentationPageRoute`.
- Presented: What a presentation shell needs from the motion it presents: where it stands, and the two commands, at stamped times.
- PresentedProgress: A presentation that rides one progress from 0, hidden, to 1, shown.
- RenderLastPresented: A box that knows where it was presented: each paint keeps the transform from the box to its nearest repaint boundary and the box's size, and `lastPresented` puts them on screen.
- showPresentation: Presents `route` from `context` at `level` and completes with its result.
