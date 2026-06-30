#import "fooLastfmMacPreferences.h"
#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>

static NSString *const kEnabledKey = @"foo_glass_macos.enabled";
static const void *kGlassViewKey = &kGlassViewKey;
static const void *kOriginalBackgroundKey = &kOriginalBackgroundKey;
static const void *kOriginalDrawsBackgroundKey = &kOriginalDrawsBackgroundKey;
static const void *kOriginalLayerColorKey = &kOriginalLayerColorKey;
static const void *kHeaderGlassKey = &kHeaderGlassKey;

@interface FB2KPassThroughGlassView : NSVisualEffectView
@end
@implementation FB2KPassThroughGlassView
- (NSView *)hitTest:(NSPoint)point { return nil; }
@end

@interface FB2KHeaderGlassView : FB2KPassThroughGlassView
@property(weak) NSTableView *tableView;
@property(strong) NSMutableArray<NSTextField *> *titleLabels;
@property(strong) NSMutableArray<NSBox *> *separators;
- (void)syncColumns;
@end
@implementation FB2KHeaderGlassView
- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _titleLabels = [NSMutableArray array];
        _separators = [NSMutableArray array];
    }
    return self;
}
- (void)syncColumns {
    NSTableView *table = self.tableView;
    NSTableHeaderView *header = table.headerView;
    if (!table || !header) return;
    while (self.titleLabels.count < table.tableColumns.count) {
        NSTextField *label = [NSTextField labelWithString:@""];
        label.font = [NSFont systemFontOfSize:11 weight:NSFontWeightSemibold];
        label.textColor = NSColor.labelColor;
        label.lineBreakMode = NSLineBreakByTruncatingTail;
        label.drawsBackground = NO;
        [self addSubview:label];
        [self.titleLabels addObject:label];
    }
    while (self.separators.count + 1 < table.tableColumns.count) {
        NSBox *line = [[NSBox alloc] initWithFrame:NSZeroRect];
        line.boxType = NSBoxSeparator;
        [self addSubview:line];
        [self.separators addObject:line];
    }
    for (NSUInteger index = 0; index < table.tableColumns.count; index++) {
        NSTableColumn *column = table.tableColumns[index];
        NSRect rect = [header headerRectOfColumn:index];
        NSTextField *label = self.titleLabels[index];
        label.stringValue = column.headerCell.stringValue ?: @"";
        label.frame = NSInsetRect(rect, 8, 3);
        if (index < self.separators.count)
            self.separators[index].frame = NSMakeRect(NSMaxX(rect) - 1, NSMinY(rect) + 4, 1, MAX(1, NSHeight(rect) - 8));
    }
}
@end

static NSTimer *gRefreshTimer;
static BOOL gEnabled = YES;

static BOOL isMainFoobarWindow(NSWindow *window) {
    if (!window || [window isKindOfClass:NSPanel.class]) return NO;
    if (window.contentView == nil || window.styleMask == NSWindowStyleMaskBorderless) return NO;
    NSString *title = window.title.lowercaseString;
    return [title containsString:@"foobar2000"] || window == NSApp.mainWindow || window == NSApp.keyWindow;
}

static void makeViewTransparent(NSView *view) {
    if (!view || [view isKindOfClass:FB2KPassThroughGlassView.class]) return;

    if ([view isKindOfClass:NSScrollView.class]) {
        NSScrollView *scroll = (NSScrollView *)view;
        if (!objc_getAssociatedObject(scroll, kOriginalDrawsBackgroundKey))
            objc_setAssociatedObject(scroll, kOriginalDrawsBackgroundKey, @(scroll.drawsBackground), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        scroll.drawsBackground = NO;
        scroll.backgroundColor = NSColor.clearColor;
    } else if ([view isKindOfClass:NSClipView.class]) {
        NSClipView *clip = (NSClipView *)view;
        if (!objc_getAssociatedObject(clip, kOriginalDrawsBackgroundKey))
            objc_setAssociatedObject(clip, kOriginalDrawsBackgroundKey, @(clip.drawsBackground), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!objc_getAssociatedObject(clip, kOriginalBackgroundKey))
            objc_setAssociatedObject(clip, kOriginalBackgroundKey, clip.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        clip.drawsBackground = NO;
        clip.backgroundColor = NSColor.clearColor;
    } else if ([view isKindOfClass:NSTableView.class]) {
        NSTableView *table = (NSTableView *)view;
        if (!objc_getAssociatedObject(table, kOriginalBackgroundKey))
            objc_setAssociatedObject(table, kOriginalBackgroundKey, table.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        table.backgroundColor = NSColor.clearColor;
        NSTableHeaderView *header = table.headerView;
        if (header) {
            header.wantsLayer = YES;
            header.layer.backgroundColor = NSColor.clearColor.CGColor;
            for (NSTableColumn *column in table.tableColumns) {
                NSCell *cell = column.headerCell;
                if ([cell isKindOfClass:NSTextFieldCell.class]) {
                    NSTextFieldCell *textCell = (NSTextFieldCell *)cell;
                    textCell.drawsBackground = NO;
                    textCell.backgroundColor = NSColor.clearColor;
                    textCell.bezeled = NO;
                    textCell.bordered = NO;
                }
            }
            FB2KHeaderGlassView *headerGlass = objc_getAssociatedObject(header, kHeaderGlassKey);
            if (!headerGlass) {
                headerGlass = [[FB2KHeaderGlassView alloc] initWithFrame:header.bounds];
                headerGlass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
                headerGlass.material = NSVisualEffectMaterialSidebar;
                headerGlass.blendingMode = NSVisualEffectBlendingModeBehindWindow;
                headerGlass.state = NSVisualEffectStateActive;
                headerGlass.emphasized = NO;
                headerGlass.tableView = table;
                [header addSubview:headerGlass positioned:NSWindowAbove relativeTo:nil];
                objc_setAssociatedObject(header, kHeaderGlassKey, headerGlass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
            }
            headerGlass.tableView = table;
            [headerGlass syncColumns];
        }
    } else if ([view isKindOfClass:NSTableHeaderView.class]) {
        view.wantsLayer = YES;
        view.layer.backgroundColor = NSColor.clearColor.CGColor;
    } else if ([view isKindOfClass:NSTextView.class]) {
        NSTextView *text = (NSTextView *)view;
        if (!objc_getAssociatedObject(text, kOriginalDrawsBackgroundKey))
            objc_setAssociatedObject(text, kOriginalDrawsBackgroundKey, @(text.drawsBackground), OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        if (!objc_getAssociatedObject(text, kOriginalBackgroundKey))
            objc_setAssociatedObject(text, kOriginalBackgroundKey, text.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        text.drawsBackground = NO;
        text.backgroundColor = NSColor.clearColor;
    } else if ([view isKindOfClass:NSBox.class]) {
        NSBox *box = (NSBox *)view;
        if (!objc_getAssociatedObject(box, kOriginalBackgroundKey))
            objc_setAssociatedObject(box, kOriginalBackgroundKey, box.fillColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        box.fillColor = NSColor.clearColor;
    }

    if (view.wantsLayer && view.layer.backgroundColor) {
        if (!objc_getAssociatedObject(view, kOriginalLayerColorKey))
            objc_setAssociatedObject(view, kOriginalLayerColorKey, (__bridge id)view.layer.backgroundColor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        view.layer.backgroundColor = NSColor.clearColor.CGColor;
    }
    for (NSView *child in view.subviews) makeViewTransparent(child);
}

static void restoreView(NSView *view) {
    if (!view || [view isKindOfClass:FB2KPassThroughGlassView.class]) return;
    NSNumber *draws = objc_getAssociatedObject(view, kOriginalDrawsBackgroundKey);
    NSColor *color = objc_getAssociatedObject(view, kOriginalBackgroundKey);
    id layerColor = objc_getAssociatedObject(view, kOriginalLayerColorKey);
    if ([view isKindOfClass:NSScrollView.class]) {
        NSScrollView *v = (NSScrollView *)view; if (draws) v.drawsBackground = draws.boolValue;
    } else if ([view isKindOfClass:NSClipView.class]) {
        NSClipView *v = (NSClipView *)view; if (draws) v.drawsBackground = draws.boolValue; if (color) v.backgroundColor = color;
    } else if ([view isKindOfClass:NSTableView.class]) {
        NSTableView *table = (NSTableView *)view;
        if (color) table.backgroundColor = color;
        FB2KHeaderGlassView *headerGlass = objc_getAssociatedObject(table.headerView, kHeaderGlassKey);
        [headerGlass removeFromSuperview];
        if (table.headerView) objc_setAssociatedObject(table.headerView, kHeaderGlassKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    } else if ([view isKindOfClass:NSTextView.class]) {
        NSTextView *v = (NSTextView *)view; if (draws) v.drawsBackground = draws.boolValue; if (color) v.backgroundColor = color;
    } else if ([view isKindOfClass:NSBox.class]) {
        if (color) ((NSBox *)view).fillColor = color;
    }
    if (layerColor && view.layer) view.layer.backgroundColor = (__bridge CGColorRef)layerColor;
    for (NSView *child in view.subviews) restoreView(child);
}

static void applyToWindow(NSWindow *window) {
    if (!isMainFoobarWindow(window)) return;
    NSView *content = window.contentView;
    NSView *frameView = content.superview ?: content;
    FB2KPassThroughGlassView *glass = objc_getAssociatedObject(window, kGlassViewKey);
    if (!glass) {
        glass = [[FB2KPassThroughGlassView alloc] initWithFrame:frameView.bounds];
        glass.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        glass.material = NSVisualEffectMaterialUnderWindowBackground;
        glass.blendingMode = NSVisualEffectBlendingModeBehindWindow;
        glass.state = NSVisualEffectStateActive;
        glass.emphasized = YES;
        [frameView addSubview:glass positioned:NSWindowBelow relativeTo:content];
        objc_setAssociatedObject(window, kGlassViewKey, glass, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    window.opaque = NO;
    window.backgroundColor = NSColor.clearColor;
    window.titlebarAppearsTransparent = YES;
    window.movableByWindowBackground = NO;
    makeViewTransparent(content);
}

static void restoreWindow(NSWindow *window) {
    FB2KPassThroughGlassView *glass = objc_getAssociatedObject(window, kGlassViewKey);
    [glass removeFromSuperview];
    objc_setAssociatedObject(window, kGlassViewKey, nil, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    restoreView(window.contentView);
    window.opaque = YES;
    window.backgroundColor = NSColor.windowBackgroundColor;
    window.titlebarAppearsTransparent = NO;
}

static void refreshAllWindows(void) {
    for (NSWindow *window in NSApp.windows) {
        if (gEnabled) applyToWindow(window); else if (objc_getAssociatedObject(window, kGlassViewKey)) restoreWindow(window);
    }
}

void glass_initialize(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
        if ([defaults objectForKey:kEnabledKey] != nil) gEnabled = [defaults boolForKey:kEnabledKey];
        refreshAllWindows();
        gRefreshTimer = [NSTimer scheduledTimerWithTimeInterval:1.0 repeats:YES block:^(NSTimer *timer) { refreshAllWindows(); }];
    });
}
void glass_shutdown(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ [gRefreshTimer invalidate]; gRefreshTimer = nil; for (NSWindow *w in NSApp.windows) restoreWindow(w); });
}
void glass_toggle(void) {
    dispatch_async(dispatch_get_main_queue(), ^{ gEnabled = !gEnabled; [NSUserDefaults.standardUserDefaults setBool:gEnabled forKey:kEnabledKey]; refreshAllWindows(); });
}
bool glass_is_enabled(void) { return gEnabled; }
