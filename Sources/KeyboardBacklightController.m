#import "KeyboardBacklightController.h"
#import <dlfcn.h>
#import <objc/message.h>

@interface KeyboardBacklightController ()
@property(nonatomic, strong) id client;
@property(nonatomic) uint64_t keyboardID;
@property(nonatomic, readwrite) BOOL available;
@end

@implementation KeyboardBacklightController

- (instancetype)init {
    self = [super init];
    if (!self) {
        return nil;
    }

    [self connectClientIfNeeded];
    return self;
}

- (BOOL)connectClientIfNeeded {
    if (self.client) {
        return YES;
    }

    [[NSBundle bundleWithPath:@"/System/Library/PrivateFrameworks/CoreBrightness.framework"] load];
    dlopen("/System/Library/PrivateFrameworks/CoreBrightness.framework/CoreBrightness", RTLD_NOW);
    Class clientClass = NSClassFromString(@"KeyboardBrightnessClient");
    if (!clientClass) {
        NSLog(@"KeyboardBrightnessClient is unavailable on this macOS build.");
        self.available = NO;
        return NO;
    }

    self.client = ((id (*)(id, SEL))objc_msgSend)((id)clientClass, @selector(alloc));
    self.client = ((id (*)(id, SEL))objc_msgSend)(self.client, @selector(init));
    self.keyboardID = 0;

    SEL copyIDs = NSSelectorFromString(@"copyKeyboardBacklightIDs");
    if ([self.client respondsToSelector:copyIDs]) {
        NSArray *ids = ((NSArray *(*)(id, SEL))objc_msgSend)(self.client, copyIDs);
        if ([ids.firstObject respondsToSelector:@selector(unsignedLongLongValue)]) {
            self.keyboardID = [ids.firstObject unsignedLongLongValue];
        }
    }

    if (self.keyboardID == 0) {
        self.keyboardID = 1;
        NSLog(@"Keyboard backlight IDs were unavailable; falling back to keyboard id 1.");
    }

    self.available = YES;
    return YES;
}

- (double)brightness {
    if (![self connectClientIfNeeded] || !self.available) {
        return 0.0;
    }

    SEL selector = NSSelectorFromString(@"brightnessForKeyboard:");
    if (![self.client respondsToSelector:selector]) {
        return 0.0;
    }

    float value = ((float (*)(id, SEL, uint64_t))objc_msgSend)(self.client, selector, self.keyboardID);
    if (value < 0.0f) {
        return 0.5;
    }

    return MAX(0.0, MIN(1.0, value));
}

- (void)setBrightness:(double)value {
    if (![self connectClientIfNeeded] || !self.available) {
        return;
    }

    value = MAX(0.0, MIN(1.0, value));

    SEL autoSelector = NSSelectorFromString(@"enableAutoBrightness:forKeyboard:");
    if ([self.client respondsToSelector:autoSelector]) {
        ((BOOL (*)(id, SEL, BOOL, uint64_t))objc_msgSend)(self.client,
                                                         autoSelector,
                                                         NO,
                                                         self.keyboardID);
    }

    SEL fullSelector = NSSelectorFromString(@"setBrightness:fadeSpeed:commit:forKeyboard:");
    if ([self.client respondsToSelector:fullSelector]) {
        ((BOOL (*)(id, SEL, float, int, BOOL, uint64_t))objc_msgSend)(self.client,
                                                                     fullSelector,
                                                                     (float)value,
                                                                     350,
                                                                     YES,
                                                                     self.keyboardID);
        return;
    }

    SEL simpleSelector = NSSelectorFromString(@"setBrightness:forKeyboard:");
    if ([self.client respondsToSelector:simpleSelector]) {
        ((BOOL (*)(id, SEL, float, uint64_t))objc_msgSend)(self.client,
                                                          simpleSelector,
                                                          (float)value,
                                                          self.keyboardID);
    }
}

- (void)applyBrightnessWithoutChangingAutoMode:(double)value {
    if (![self connectClientIfNeeded] || !self.available) {
        return;
    }

    value = MAX(0.0, MIN(1.0, value));

    SEL fullSelector = NSSelectorFromString(@"setBrightness:fadeSpeed:commit:forKeyboard:");
    if ([self.client respondsToSelector:fullSelector]) {
        ((BOOL (*)(id, SEL, float, int, BOOL, uint64_t))objc_msgSend)(self.client,
                                                                     fullSelector,
                                                                     (float)value,
                                                                     150,
                                                                     YES,
                                                                     self.keyboardID);
        return;
    }

    SEL simpleSelector = NSSelectorFromString(@"setBrightness:forKeyboard:");
    if ([self.client respondsToSelector:simpleSelector]) {
        ((BOOL (*)(id, SEL, float, uint64_t))objc_msgSend)(self.client,
                                                          simpleSelector,
                                                          (float)value,
                                                          self.keyboardID);
    }
}

- (BOOL)autoBrightnessEnabled {
    if (![self connectClientIfNeeded] || !self.available) {
        return NO;
    }

    SEL selector = NSSelectorFromString(@"isAutoBrightnessEnabledForKeyboard:");
    if (![self.client respondsToSelector:selector]) {
        return NO;
    }

    return ((BOOL (*)(id, SEL, uint64_t))objc_msgSend)(self.client, selector, self.keyboardID);
}

- (void)setAutoBrightnessEnabled:(BOOL)enabled {
    if (![self connectClientIfNeeded] || !self.available) {
        return;
    }

    if (enabled && self.brightness <= 0.01) {
        [self applyBrightnessWithoutChangingAutoMode:0.08];
    }

    SEL selector = NSSelectorFromString(@"enableAutoBrightness:forKeyboard:");
    if ([self.client respondsToSelector:selector]) {
        ((BOOL (*)(id, SEL, BOOL, uint64_t))objc_msgSend)(self.client,
                                                         selector,
                                                         enabled,
                                                         self.keyboardID);

        if (enabled) {
            for (uint64_t fallbackID = 0; fallbackID <= 3; fallbackID++) {
                if (fallbackID == self.keyboardID) {
                    continue;
                }

                ((BOOL (*)(id, SEL, BOOL, uint64_t))objc_msgSend)(self.client,
                                                                 selector,
                                                                 YES,
                                                                 fallbackID);
            }
        }
    }

    if (enabled) {
        [self releaseClient];
    }
}

- (void)restoreAutoBrightness {
    [self setAutoBrightnessEnabled:YES];
}

- (void)releaseClient {
    if (!self.client) {
        return;
    }

    SEL unregisterSelector = NSSelectorFromString(@"unregisterKeyboardNotificationBlock");
    if ([self.client respondsToSelector:unregisterSelector]) {
        ((void (*)(id, SEL))objc_msgSend)(self.client, unregisterSelector);
    }

    self.client = nil;
}

@end
