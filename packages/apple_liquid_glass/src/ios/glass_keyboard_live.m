#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>

#import "../glass_platform.h"

// UIKit posts nothing while the keyboard moves under a finger, and its
// notifications give only where a move ends. A probe of no height rides on
// top of the keyboard as the input accessory of Flutter's text input view,
// and a display link reads where its presentation stands in each frame.
// Flutter's engine owns that class, so the accessory is added to it at run
// time, once Dart lays its first region a finger may drag the keyboard from;
// where the class is missing, or defines an accessory of its own, nothing is
// installed and Dart keeps the view insets.
//
// A hidden scroll view's pan lies on the Flutter view beside Flutter's own
// touches, so UIKit's interactive keyboard dismissal follows a finger that
// drags down, when the touch landed where Dart says a drag may pull the
// keyboard: Dart hit-tests each touch as it lands, before the finger moves
// far enough for the pan to begin.

static GlassKeyboardFrame glassKeyboardFrame;
static NSData *glassDismissPoints;

// How far a touch may lie from where Dart saw it land: its touches are
// coalesced to the display's frames.
static const CGFloat glassDismissSlop = 24;

@interface GlassKeyboardProbe : UIView
@property(nonatomic, weak) UIView *measured;
@property(nonatomic, copy) void (^moved)(void);
@property(nonatomic) CADisplayLink *link;
@property(nonatomic) CFTimeInterval sampledAt;
@property(nonatomic) NSInteger stillFrames;
@property(nonatomic) BOOL dragging;
@property(nonatomic) double draggedFrom;
- (void)wake;
@end

@implementation GlassKeyboardProbe

- (instancetype)init {
  self = [super initWithFrame:CGRectMake(0, 0, 0, 0)];
  if (self == nil) return nil;
  self.userInteractionEnabled = NO;
  self.autoresizingMask = UIViewAutoresizingFlexibleWidth;
  NSNotificationCenter *center = NSNotificationCenter.defaultCenter;
  for (NSNotificationName name in @[
         UIKeyboardWillShowNotification, UIKeyboardWillHideNotification,
         UIKeyboardWillChangeFrameNotification
       ]) {
    [center addObserver:self selector:@selector(wake) name:name object:nil];
  }
  return self;
}

- (CGSize)intrinsicContentSize {
  return CGSizeMake(UIViewNoIntrinsicMetric, 0);
}

- (void)didMoveToWindow {
  [super didMoveToWindow];
  if (self.window != nil) {
    [self wake];
    return;
  }
  // Focus passing from one field to the next takes the probe out of its
  // window and back within one turn of the run loop.
  dispatch_async(dispatch_get_main_queue(), ^{
    if (self.window != nil) return;
    [self.link invalidate];
    self.link = nil;
    [self settle];
  });
}

// Off its window the probe rides on no keyboard.
- (void)settle {
  GlassKeyboardFrame *frame = &glassKeyboardFrame;
  BOOL changed = frame->height != 0 || frame->moving != 0 || frame->interactive != 0;
  *frame = (GlassKeyboardFrame){.period = frame->period};
  if (changed && self.moved != nil) self.moved();
}

- (void)wake {
  self.stillFrames = 0;
  if (self.link != nil || self.window == nil) return;
  self.sampledAt = 0;
  self.link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick:)];
  [self.link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
}

// The probe's top over the bottom of the measured view, as the screen shows
// it now: the presentation tree holds where each ancestor's animation stands.
- (double)measure {
  UIView *measured = self.measured;
  UIWindow *window = self.window;
  if (measured.window == nil || window == nil) return 0;
  CALayer *layer = self.layer.presentationLayer ?: self.layer;
  CALayer *root = window.layer.presentationLayer ?: window.layer;
  CGPoint top = [layer convertPoint:CGPointMake(0, 0) toLayer:root];
  CGPoint inMeasured = [measured convertPoint:top fromCoordinateSpace:window];
  double bottom = measured.bounds.size.height;
  return MAX(0, MIN(bottom, bottom - inMeasured.y));
}

- (void)tick:(CADisplayLink *)link {
  double height = [self measure];
  glassKeyboardFrame.period = link.targetTimestamp - link.timestamp;
  [self record:height at:link.timestamp];
  if (self.stillFrames > 30 && !self.dragging) {
    [self.link invalidate];
    self.link = nil;
  }
}

- (void)record:(double)height at:(CFTimeInterval)time {
  GlassKeyboardFrame *frame = &glassKeyboardFrame;
  double change = height - frame->height;
  BOOL wasMoving = frame->moving != 0;
  BOOL wasInteractive = frame->interactive != 0;
  if (fabs(change) > 0.01) {
    double elapsed = time - self.sampledAt;
    frame->velocity = self.sampledAt > 0 && elapsed > 0 && elapsed < 0.1 ? change / elapsed : 0;
    frame->height = height;
    frame->moving = 1;
    self.stillFrames = 0;
  } else if (++self.stillFrames >= 2) {
    frame->moving = 0;
    frame->velocity = 0;
  }
  frame->interactive = self.dragging && frame->height < self.draggedFrom - 0.5 ? 1 : 0;
  self.sampledAt = time;
  BOOL started = !wasMoving && frame->moving != 0;
  if ((started || wasInteractive != (frame->interactive != 0)) && self.moved != nil) {
    self.moved();
  }
}

@end

@interface GlassKeyboardDismissScroll : UIScrollView
@property(nonatomic, weak) GlassKeyboardProbe *probe;
@end

@implementation GlassKeyboardDismissScroll

- (BOOL)gestureRecognizerShouldBegin:(UIGestureRecognizer *)recognizer {
  if (recognizer != self.panGestureRecognizer) {
    return [super gestureRecognizerShouldBegin:recognizer];
  }
  if (glassKeyboardFrame.height <= 0) return NO;
  UIPanGestureRecognizer *pan = (UIPanGestureRecognizer *)recognizer;
  CGPoint at = [pan locationInView:pan.view];
  CGPoint moved = [pan translationInView:pan.view];
  CGPoint start = CGPointMake(at.x - moved.x, at.y - moved.y);
  const CGPoint *points = glassDismissPoints.bytes;
  NSUInteger count = glassDismissPoints.length / sizeof(CGPoint);
  for (NSUInteger i = 0; i < count; i++) {
    if (fabs(points[i].x - start.x) <= glassDismissSlop &&
        fabs(points[i].y - start.y) <= glassDismissSlop) {
      return [super gestureRecognizerShouldBegin:recognizer];
    }
  }
  return NO;
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)recognizer
    shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)other {
  return YES;
}

- (void)dragged:(UIPanGestureRecognizer *)pan {
  GlassKeyboardProbe *probe = self.probe;
  switch (pan.state) {
    case UIGestureRecognizerStateBegan:
      probe.draggedFrom = glassKeyboardFrame.height;
      probe.dragging = YES;
      [probe wake];
      break;
    case UIGestureRecognizerStateEnded:
    case UIGestureRecognizerStateCancelled:
    case UIGestureRecognizerStateFailed:
      probe.dragging = NO;
      [probe wake];
      break;
    default:
      break;
  }
}

@end

static GlassKeyboardProbe *glassProbe;
static GlassKeyboardDismissScroll *glassDismissScroll;

static id glass_input_accessory_view(id self, SEL _cmd) {
  return glassProbe;
}

static UIView *glass_first_responder_in(UIView *view, Class inputClass) {
  if ([view isKindOfClass:inputClass] && view.isFirstResponder) return view;
  for (UIView *subview in view.subviews) {
    UIView *found = glass_first_responder_in(subview, inputClass);
    if (found != nil) return found;
  }
  return nil;
}

GlassNativeKeyboardTrack glass_keyboard_track(void *view, void (^moved)(void)) {
  static BOOL installed;
  Class inputClass = NSClassFromString(@"FlutterTextInputView");
  if (inputClass == nil) return GlassNativeKeyboardTrackNoInputView;
  if (!installed) {
    installed = class_addMethod(inputClass, @selector(inputAccessoryView),
                                (IMP)glass_input_accessory_view, "@@:");
    if (!installed) return GlassNativeKeyboardTrackAccessoryTaken;
    glassProbe = [[GlassKeyboardProbe alloc] init];
  }
  UIView *flutterView = (__bridge UIView *)view;
  glassProbe.measured = flutterView;
  glassProbe.moved = moved;
  glassDismissPoints = nil;

  if (glassDismissScroll == nil) {
    GlassKeyboardDismissScroll *scroll = [[GlassKeyboardDismissScroll alloc] init];
    scroll.hidden = YES;
    scroll.userInteractionEnabled = NO;
    scroll.scrollsToTop = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    UIPanGestureRecognizer *pan = scroll.panGestureRecognizer;
    pan.cancelsTouchesInView = NO;
    pan.delaysTouchesBegan = NO;
    pan.delaysTouchesEnded = NO;
    [pan addTarget:scroll action:@selector(dragged:)];
    glassDismissScroll = scroll;
  }
  glassDismissScroll.probe = glassProbe;
  if (glassDismissScroll.superview != flutterView) {
    glassDismissScroll.frame = flutterView.bounds;
    glassDismissScroll.contentSize = flutterView.bounds.size;
    [flutterView addSubview:glassDismissScroll];
    [flutterView addGestureRecognizer:glassDismissScroll.panGestureRecognizer];
  }

  // A keyboard already up shows the accessory once its field reloads it.
  [glass_first_responder_in(flutterView, inputClass) reloadInputViews];
  return GlassNativeKeyboardTrackTracked;
}

const GlassKeyboardFrame *glass_keyboard_frame(void) {
  return &glassKeyboardFrame;
}

void glass_keyboard_dismiss_from(const double *points, int64_t count) {
  NSMutableData *landed = [NSMutableData dataWithLength:(NSUInteger)count * sizeof(CGPoint)];
  CGPoint *out = landed.mutableBytes;
  for (int64_t i = 0; i < count; i++) out[i] = CGPointMake(points[i * 2], points[i * 2 + 1]);
  glassDismissPoints = landed;
}
