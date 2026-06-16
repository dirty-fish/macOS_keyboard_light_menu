#import <Cocoa/Cocoa.h>
#import "MenuBarAppDelegate.h"

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        NSApplication *app = [NSApplication sharedApplication];
        MenuBarAppDelegate *delegate = [MenuBarAppDelegate new];
        app.delegate = delegate;
        [app run];
    }
    return 0;
}
