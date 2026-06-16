#import "MenuBarAppDelegate.h"
#import "KeyboardBacklightController.h"
#import <math.h>
#import <signal.h>

static MenuBarAppDelegate *sharedAppDelegate;

@interface SliderViewController : NSViewController
@property(nonatomic, strong) KeyboardBacklightController *backlight;
@property(nonatomic, strong) NSSlider *slider;
@property(nonatomic, strong) NSTextField *label;
@property(nonatomic, strong) NSButton *autoCheckbox;
@property(nonatomic, strong) NSButton *quitButton;
@property(nonatomic, strong) NSTimer *autoRefreshTimer;
@property(nonatomic, strong) NSTimer *smoothSliderTimer;
@property(nonatomic) double targetBrightness;
@end

@implementation SliderViewController

- (instancetype)initWithBacklight:(KeyboardBacklightController *)backlight {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _backlight = backlight;
    }
    return self;
}

- (void)loadView {
    NSView *view = [[NSView alloc] initWithFrame:NSMakeRect(0, 0, 260, 110)];

    self.label = [NSTextField labelWithString:@"Keyboard brightness"];
    self.label.font = [NSFont systemFontOfSize:13 weight:NSFontWeightSemibold];
    self.label.translatesAutoresizingMaskIntoConstraints = NO;

    self.targetBrightness = self.backlight.brightness;
    self.slider = [NSSlider sliderWithValue:self.targetBrightness
                                   minValue:0.0
                                   maxValue:1.0
                                     target:self
                                     action:@selector(sliderChanged:)];
    self.slider.translatesAutoresizingMaskIntoConstraints = NO;
    self.slider.continuous = YES;

    self.autoCheckbox = [NSButton checkboxWithTitle:@"Auto"
                                             target:self
                                             action:@selector(autoCheckboxChanged:)];
    self.autoCheckbox.state = self.backlight.autoBrightnessEnabled ? NSControlStateValueOn : NSControlStateValueOff;
    self.autoCheckbox.translatesAutoresizingMaskIntoConstraints = NO;

    self.quitButton = [NSButton buttonWithImage:[NSImage imageWithSystemSymbolName:@"xmark.circle" accessibilityDescription:@"Quit"]
                                         target:self
                                         action:@selector(quitButtonClicked:)];
    self.quitButton.bezelStyle = NSBezelStyleRegularSquare;
    self.quitButton.bordered = NO;
    self.quitButton.translatesAutoresizingMaskIntoConstraints = NO;

    [view addSubview:self.label];
    [view addSubview:self.slider];
    [view addSubview:self.autoCheckbox];
    [view addSubview:self.quitButton];

    [NSLayoutConstraint activateConstraints:@[
        [self.label.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [self.label.trailingAnchor constraintEqualToAnchor:self.quitButton.leadingAnchor constant:-8],
        [self.label.topAnchor constraintEqualToAnchor:view.topAnchor constant:14],
        [self.quitButton.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-12],
        [self.quitButton.centerYAnchor constraintEqualToAnchor:self.label.centerYAnchor],
        [self.quitButton.widthAnchor constraintEqualToConstant:24],
        [self.quitButton.heightAnchor constraintEqualToConstant:24],
        [self.slider.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [self.slider.trailingAnchor constraintEqualToAnchor:view.trailingAnchor constant:-16],
        [self.slider.topAnchor constraintEqualToAnchor:self.label.bottomAnchor constant:10],
        [self.autoCheckbox.leadingAnchor constraintEqualToAnchor:view.leadingAnchor constant:16],
        [self.autoCheckbox.topAnchor constraintEqualToAnchor:self.slider.bottomAnchor constant:10]
    ]];

    self.view = view;

    self.autoRefreshTimer = [NSTimer scheduledTimerWithTimeInterval:0.6
                                                             target:self
                                                           selector:@selector(refreshAutoBrightnessUI:)
                                                           userInfo:nil
                                                            repeats:YES];
    self.smoothSliderTimer = [NSTimer scheduledTimerWithTimeInterval:(1.0 / 30.0)
                                                              target:self
                                                            selector:@selector(animateSliderTowardTarget:)
                                                            userInfo:nil
                                                             repeats:YES];
}

- (void)sliderChanged:(NSSlider *)sender {
    self.targetBrightness = sender.doubleValue;
    [self.backlight setBrightness:sender.doubleValue];
    self.autoCheckbox.state = NSControlStateValueOff;
}

- (void)autoCheckboxChanged:(NSButton *)sender {
    [self.backlight setAutoBrightnessEnabled:(sender.state == NSControlStateValueOn)];
    [self refreshAutoBrightnessUI:nil];
}

- (void)quitButtonClicked:(id)sender {
    [self.backlight restoreAutoBrightness];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [NSApp terminate:sender];
    });
}

- (void)refreshAutoBrightnessUI:(NSTimer *)timer {
    if (self.autoCheckbox.state != NSControlStateValueOn) {
        return;
    }

    self.targetBrightness = self.backlight.brightness;
}

- (void)animateSliderTowardTarget:(NSTimer *)timer {
    if (self.autoCheckbox.state != NSControlStateValueOn) {
        return;
    }

    double current = self.slider.doubleValue;
    double delta = self.targetBrightness - current;

    if (fabs(delta) < 0.004) {
        self.slider.doubleValue = self.targetBrightness;
        return;
    }

    self.slider.doubleValue = current + delta * 0.18;
}

- (void)dealloc {
    [self.autoRefreshTimer invalidate];
    [self.smoothSliderTimer invalidate];
}

@end

@interface MenuBarAppDelegate ()
@property(nonatomic, strong) NSStatusItem *statusItem;
@property(nonatomic, strong) NSPopover *popover;
@property(nonatomic, strong) KeyboardBacklightController *backlight;
@property(nonatomic) dispatch_source_t termSource;
@end

@implementation MenuBarAppDelegate

- (void)applicationDidFinishLaunching:(NSNotification *)notification {
    sharedAppDelegate = self;
    [self installSignalHandlers];

    self.backlight = [KeyboardBacklightController new];

    self.statusItem = [[NSStatusBar systemStatusBar] statusItemWithLength:NSVariableStatusItemLength];
    NSButton *button = self.statusItem.button;
    button.image = [NSImage imageWithSystemSymbolName:@"keyboard.fill" accessibilityDescription:@"Keyboard brightness"];
    button.action = @selector(togglePopover:);
    button.target = self;

    SliderViewController *controller = [[SliderViewController alloc] initWithBacklight:self.backlight];
    self.popover = [NSPopover new];
    self.popover.behavior = NSPopoverBehaviorTransient;
    self.popover.contentSize = NSMakeSize(260, 110);
    self.popover.contentViewController = controller;
}

- (void)installSignalHandlers {
    signal(SIGTERM, SIG_IGN);

    self.termSource = dispatch_source_create(DISPATCH_SOURCE_TYPE_SIGNAL,
                                             SIGTERM,
                                             0,
                                             dispatch_get_main_queue());
    dispatch_source_set_event_handler(self.termSource, ^{
        [sharedAppDelegate restoreAutoAndTerminateSoon];
    });
    dispatch_resume(self.termSource);
}

- (void)restoreAutoAndTerminateSoon {
    [self.backlight restoreAutoBrightness];

    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.3 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [NSApp terminate:nil];
    });
}

- (void)togglePopover:(id)sender {
    if (self.popover.shown) {
        [self.popover performClose:sender];
        return;
    }

    NSButton *button = self.statusItem.button;
    [self.popover showRelativeToRect:button.bounds ofView:button preferredEdge:NSRectEdgeMinY];
}

- (void)applicationWillTerminate:(NSNotification *)notification {
    [self.backlight restoreAutoBrightness];
}

@end
