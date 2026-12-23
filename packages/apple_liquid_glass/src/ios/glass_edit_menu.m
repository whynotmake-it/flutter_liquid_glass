#import <UIKit/UIKit.h>

#import "glass_platform.h"

// Lies over the Flutter view, takes no touch, and accessibility skips it.
// While its menu shows it is the first responder, so the system's commands in
// the menu reach the cut:, copy:, paste:, delete: and selectAll: it performs
// for the items of those commands.
@interface GlassEditMenuResponder : UIView <UIEditMenuInteractionDelegate>
@property(nonatomic) int64_t number;
@property(nonatomic) CGRect target;
@property(nonatomic, copy) NSArray<NSString *> *titles;
@property(nonatomic, copy) NSArray<NSNumber *> *commands;
@property(nonatomic, copy) void (^event)(int64_t index);
@property(nonatomic, strong) id interaction;
@property(nonatomic) BOOL done;
@end

static GlassEditMenuResponder *glassEditMenuShown;
static int64_t glassEditMenuNumber;

static SEL GlassSelectorOf(GlassNativeEditCommand command) {
  switch (command) {
    case GlassNativeEditCommandCut:
      return @selector(cut:);
    case GlassNativeEditCommandCopy:
      return @selector(copy:);
    case GlassNativeEditCommandPaste:
      return @selector(paste:);
    case GlassNativeEditCommandDelete:
      return @selector(delete:);
    case GlassNativeEditCommandSelectAll:
      return @selector(selectAll:);
    case GlassNativeEditCommandNone:
      return NULL;
  }
  return NULL;
}

API_AVAILABLE(ios(16.0))
static UICommand *GlassCommandIn(UIMenuElement *element, SEL action) {
  if ([element isKindOfClass:[UICommand class]]) {
    UICommand *command = (UICommand *)element;
    return command.action == action ? command : nil;
  }
  if (![element isKindOfClass:[UIMenu class]]) return nil;
  for (UIMenuElement *child in ((UIMenu *)element).children) {
    UICommand *found = GlassCommandIn(child, action);
    if (found != nil) return found;
  }
  return nil;
}

@implementation GlassEditMenuResponder

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
  return nil;
}

- (BOOL)canBecomeFirstResponder {
  return YES;
}

- (NSInteger)indexOf:(SEL)action {
  for (NSUInteger i = 0; i < self.commands.count; i++) {
    if (GlassSelectorOf(self.commands[i].longLongValue) == action) return (NSInteger)i;
  }
  return -1;
}

- (BOOL)canPerformAction:(SEL)action withSender:(id)sender {
  return [self indexOf:action] >= 0;
}

- (void)choose:(NSInteger)index {
  if (self.done || index < 0) return;
  self.event(index);
}

- (void)cut:(id)sender {
  [self choose:[self indexOf:_cmd]];
}

- (void)copy:(id)sender {
  [self choose:[self indexOf:_cmd]];
}

- (void)paste:(id)sender {
  [self choose:[self indexOf:_cmd]];
}

- (void)delete:(id)sender {
  [self choose:[self indexOf:_cmd]];
}

- (void)selectAll:(id)sender {
  [self choose:[self indexOf:_cmd]];
}

- (UIMenu *)editMenuInteraction:(UIEditMenuInteraction *)interaction
           menuForConfiguration:(UIEditMenuConfiguration *)configuration
               suggestedActions:(NSArray<UIMenuElement *> *)suggestedActions
    API_AVAILABLE(ios(16.0)) {
  UIMenu *suggested = [UIMenu menuWithChildren:suggestedActions];
  NSMutableArray<UIMenuElement *> *items = [NSMutableArray array];
  __weak GlassEditMenuResponder *weakSelf = self;
  for (NSUInteger i = 0; i < self.titles.count; i++) {
    SEL action = GlassSelectorOf(self.commands[i].longLongValue);
    if (action != NULL) {
      UICommand *command = GlassCommandIn(suggested, action);
      [items addObject:command ?: [UICommand commandWithTitle:self.titles[i]
                                                         image:nil
                                                        action:action
                                                  propertyList:nil]];
      continue;
    }
    [items addObject:[UIAction actionWithTitle:self.titles[i]
                                         image:nil
                                    identifier:nil
                                       handler:^(__kindof UIAction *chosen) {
                                         [weakSelf choose:(NSInteger)i];
                                       }]];
  }
  return [UIMenu menuWithChildren:items];
}

- (CGRect)editMenuInteraction:(UIEditMenuInteraction *)interaction
    targetRectForConfiguration:(UIEditMenuConfiguration *)configuration API_AVAILABLE(ios(16.0)) {
  return self.target;
}

// UIKit runs the item chosen before it starts to close the menu. The menu
// tells Dart it closed once the close has played: Dart's answer takes this
// view down, which would cut the close short.
- (void)editMenuInteraction:(UIEditMenuInteraction *)interaction
    willDismissMenuForConfiguration:(UIEditMenuConfiguration *)configuration
                           animator:(id<UIEditMenuInteractionAnimating>)animator
    API_AVAILABLE(ios(16.0)) {
  __weak GlassEditMenuResponder *weakSelf = self;
  [animator addCompletion:^{
    GlassEditMenuResponder *menu = weakSelf;
    if (menu == nil || menu.done) return;
    void (^event)(int64_t) = menu.event;
    [menu takeDown];
    event(-1);
  }];
}

- (void)takeDown {
  self.done = YES;
  if (glassEditMenuShown == self) glassEditMenuShown = nil;
  if (@available(iOS 16.0, *)) {
    [(UIEditMenuInteraction *)self.interaction dismissMenu];
  }
  if (self.isFirstResponder) [self resignFirstResponder];
  [self removeFromSuperview];
}

@end

int glass_edit_menu_available(void) {
  if (@available(iOS 16.0, *)) return 1;
  return 0;
}

static void GlassEditMenuFill(GlassEditMenuResponder *menu, double left, double top,
                              double width, double height, const char *const *titles,
                              const int64_t *commands, int64_t count) {
  menu.target = CGRectMake(left, top, width, height);
  NSMutableArray<NSString *> *named = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
  NSMutableArray<NSNumber *> *kinds = [NSMutableArray arrayWithCapacity:(NSUInteger)count];
  for (int64_t i = 0; i < count; i++) {
    [named addObject:[NSString stringWithUTF8String:titles[i]] ?: @""];
    [kinds addObject:@(commands[i])];
  }
  menu.titles = named;
  menu.commands = kinds;
}

int64_t glass_edit_menu_present(void *view, double left, double top, double width,
                                double height, const char *const *titles,
                                const int64_t *commands, int64_t count,
                                void (^event)(int64_t index)) {
  if (@available(iOS 16.0, *)) {
    [glassEditMenuShown takeDown];
    UIView *flutterView = (__bridge UIView *)view;
    if (flutterView == nil) return 0;
    GlassEditMenuResponder *menu = [[GlassEditMenuResponder alloc] initWithFrame:flutterView.bounds];
    menu.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    menu.backgroundColor = UIColor.clearColor;
    menu.accessibilityElementsHidden = YES;
    menu.number = ++glassEditMenuNumber;
    menu.event = event;
    GlassEditMenuFill(menu, left, top, width, height, titles, commands, count);
    UIEditMenuInteraction *interaction = [[UIEditMenuInteraction alloc] initWithDelegate:menu];
    menu.interaction = interaction;
    [menu addInteraction:interaction];
    [flutterView addSubview:menu];
    [menu becomeFirstResponder];
    glassEditMenuShown = menu;
    UIEditMenuConfiguration *configuration =
        [UIEditMenuConfiguration configurationWithIdentifier:nil sourcePoint:CGPointMake(0, 0)];
    [interaction presentEditMenuWithConfiguration:configuration];
    return menu.number;
  }
  return 0;
}

void glass_edit_menu_move(int64_t number, double left, double top, double width, double height,
                          const char *const *titles, const int64_t *commands, int64_t count) {
  if (@available(iOS 16.0, *)) {
    GlassEditMenuResponder *menu = glassEditMenuShown;
    if (menu == nil || menu.number != number || menu.done) return;
    BOOL same = menu.titles.count == (NSUInteger)count;
    for (int64_t i = 0; same && i < count; i++) {
      NSString *title = [NSString stringWithUTF8String:titles[i]] ?: @"";
      same = [menu.titles[i] isEqualToString:title] && menu.commands[i].longLongValue == commands[i];
    }
    GlassEditMenuFill(menu, left, top, width, height, titles, commands, count);
    UIEditMenuInteraction *interaction = menu.interaction;
    if (!same) [interaction reloadVisibleMenu];
    [interaction updateVisibleMenuPositionAnimated:NO];
  }
}

void glass_edit_menu_dismiss(int64_t number) {
  GlassEditMenuResponder *menu = glassEditMenuShown;
  if (menu == nil || menu.number != number) return;
  [menu takeDown];
}
