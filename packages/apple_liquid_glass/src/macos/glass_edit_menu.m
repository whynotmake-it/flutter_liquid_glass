#import <AppKit/AppKit.h>

#import "glass_platform.h"

// Keeps the item AppKit sends its action for, and the last one highlighted,
// should a menu closed by a choice not have sent the action yet.
@interface GlassEditMenuChoice : NSObject <NSMenuDelegate>
@property(nonatomic) NSInteger chosen;
@property(nonatomic) NSInteger highlighted;
@end

@implementation GlassEditMenuChoice

- (void)choose:(NSMenuItem *)item {
  self.chosen = item.tag;
}

- (void)menu:(NSMenu *)menu willHighlightItem:(NSMenuItem *)item {
  self.highlighted = item == nil ? -1 : item.tag;
}

@end

static NSMenu *glassEditMenuShown;

static NSView *glassFlutterViewIn(NSView *view) {
  Class flutterView = NSClassFromString(@"FlutterView");
  if (flutterView != nil && [view isKindOfClass:flutterView]) return view;
  for (NSView *subview in view.subviews) {
    NSView *found = glassFlutterViewIn(subview);
    if (found != nil) return found;
  }
  return nil;
}

int64_t glass_edit_menu_open(double x, double y, const char *const *titles, int64_t count) {
  if (glassEditMenuShown != nil) return -1;
  NSWindow *window = NSApp.keyWindow ?: NSApp.mainWindow;
  NSView *view = glassFlutterViewIn(window.contentView) ?: window.contentView;
  if (view == nil) return -1;
  GlassEditMenuChoice *choice = [[GlassEditMenuChoice alloc] init];
  choice.chosen = -1;
  choice.highlighted = -1;
  NSMenu *menu = [[NSMenu alloc] initWithTitle:@""];
  menu.autoenablesItems = NO;
  menu.delegate = choice;
  for (int64_t i = 0; i < count; i++) {
    NSString *title = [NSString stringWithUTF8String:titles[i]] ?: @"";
    NSMenuItem *item = [[NSMenuItem alloc] initWithTitle:title
                                                  action:@selector(choose:)
                                           keyEquivalent:@""];
    item.target = choice;
    item.tag = (NSInteger)i;
    [menu addItem:item];
  }
  NSPoint at = view.isFlipped ? NSMakePoint(x, y) : NSMakePoint(x, NSHeight(view.bounds) - y);
  glassEditMenuShown = menu;
  BOOL picked = [menu popUpMenuPositioningItem:nil atLocation:at inView:view];
  glassEditMenuShown = nil;
  if (choice.chosen >= 0) return choice.chosen;
  return picked ? choice.highlighted : -1;
}

void glass_edit_menu_cancel(void) {
  [glassEditMenuShown cancelTracking];
}
