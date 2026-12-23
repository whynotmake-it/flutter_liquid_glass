#import <UIKit/UIKit.h>

#import "glass_platform.h"

static GlassNativeHaptic glass_haptic_generator_key(GlassNativeHaptic haptic) {
  switch (haptic) {
    case GlassNativeHapticSuccess:
    case GlassNativeHapticWarning:
    case GlassNativeHapticError:
      return GlassNativeHapticSuccess;
    case GlassNativeHapticSelection:
    case GlassNativeHapticLightImpact:
    case GlassNativeHapticMediumImpact:
    case GlassNativeHapticHeavyImpact:
    case GlassNativeHapticSoftImpact:
    case GlassNativeHapticRigidImpact:
      return haptic;
  }
}

static NSMutableDictionary<NSNumber *, UIFeedbackGenerator *> *glassHapticGenerators;
static __weak UIView *glassHapticView;

// The generator of a haptic made for view, the form UIKit asks for from iOS
// 17.5 on, or nil where view is nil or UIKit has no such form.
static UIFeedbackGenerator *glass_haptic_generator_for(GlassNativeHaptic haptic, UIView *view) {
  if (view == nil) return nil;
  if (@available(iOS 17.5, *)) {
    switch (haptic) {
      case GlassNativeHapticSelection:
        return [UISelectionFeedbackGenerator feedbackGeneratorForView:view];
      case GlassNativeHapticLightImpact:
        return [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleLight
                                                             forView:view];
      case GlassNativeHapticMediumImpact:
        return [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleMedium
                                                             forView:view];
      case GlassNativeHapticHeavyImpact:
        return [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleHeavy
                                                             forView:view];
      case GlassNativeHapticSoftImpact:
        return [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleSoft
                                                             forView:view];
      case GlassNativeHapticRigidImpact:
        return [UIImpactFeedbackGenerator feedbackGeneratorWithStyle:UIImpactFeedbackStyleRigid
                                                             forView:view];
      case GlassNativeHapticSuccess:
      case GlassNativeHapticWarning:
      case GlassNativeHapticError:
        return [UINotificationFeedbackGenerator feedbackGeneratorForView:view];
    }
  }
  return nil;
}

// The generator of a haptic made for no view, the only form before iOS 17.5.
static UIFeedbackGenerator *glass_haptic_generator_unattached(GlassNativeHaptic haptic) {
  switch (haptic) {
    case GlassNativeHapticSelection:
      return [[UISelectionFeedbackGenerator alloc] init];
    case GlassNativeHapticLightImpact:
      return [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    case GlassNativeHapticMediumImpact:
      return [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
    case GlassNativeHapticHeavyImpact:
      return [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
    case GlassNativeHapticSoftImpact:
      return [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleSoft];
    case GlassNativeHapticRigidImpact:
      return [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleRigid];
    case GlassNativeHapticSuccess:
    case GlassNativeHapticWarning:
    case GlassNativeHapticError:
      return [[UINotificationFeedbackGenerator alloc] init];
  }
}

// One generator per haptic, kept while the view they are made for stays, so
// a prepared one stays ready between plays; the notifications share one.
static UIFeedbackGenerator *glass_haptic_generator(GlassNativeHaptic haptic) {
  if (glassHapticGenerators == nil) glassHapticGenerators = [NSMutableDictionary dictionary];
  NSNumber *key = @(glass_haptic_generator_key(haptic));
  UIFeedbackGenerator *generator = glassHapticGenerators[key];
  if (generator != nil) return generator;
  generator = glass_haptic_generator_for(haptic, glassHapticView)
                  ?: glass_haptic_generator_unattached(haptic);
  glassHapticGenerators[key] = generator;
  return generator;
}

static void glass_on_main(void (^block)(void)) {
  if (NSThread.isMainThread) {
    block();
  } else {
    dispatch_async(dispatch_get_main_queue(), block);
  }
}

void glass_haptic_attach(void *view) {
  UIView *flutterView = (__bridge UIView *)view;
  glass_on_main(^{
    if (flutterView == glassHapticView) return;
    glassHapticView = flutterView;
    [glassHapticGenerators removeAllObjects];
  });
}

void glass_haptic_touch_began(void) {
  glass_on_main(^{
    [glass_haptic_generator(GlassNativeHapticSelection) prepare];
    [glass_haptic_generator(GlassNativeHapticLightImpact) prepare];
  });
}

void glass_haptic_prepare(GlassNativeHaptic haptic) {
  glass_on_main(^{
    [glass_haptic_generator(haptic) prepare];
  });
}

void glass_haptic_play(GlassNativeHaptic haptic, double intensity) {
  glass_on_main(^{
    UIFeedbackGenerator *generator = glass_haptic_generator(haptic);
    switch (haptic) {
      case GlassNativeHapticSelection:
        [(UISelectionFeedbackGenerator *)generator selectionChanged];
        break;
      case GlassNativeHapticSuccess:
        [(UINotificationFeedbackGenerator *)generator
            notificationOccurred:UINotificationFeedbackTypeSuccess];
        break;
      case GlassNativeHapticWarning:
        [(UINotificationFeedbackGenerator *)generator
            notificationOccurred:UINotificationFeedbackTypeWarning];
        break;
      case GlassNativeHapticError:
        [(UINotificationFeedbackGenerator *)generator
            notificationOccurred:UINotificationFeedbackTypeError];
        break;
      case GlassNativeHapticLightImpact:
      case GlassNativeHapticMediumImpact:
      case GlassNativeHapticHeavyImpact:
      case GlassNativeHapticSoftImpact:
      case GlassNativeHapticRigidImpact:
        [(UIImpactFeedbackGenerator *)generator
            impactOccurredWithIntensity:MAX(0, MIN(1, intensity))];
        break;
    }
    // Ready for the next play of a run, as a scrub or a wheel plays them.
    [generator prepare];
  });
}
