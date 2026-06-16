#import <Cocoa/Cocoa.h>

static void WriteIcon(NSString *path, NSInteger size) {
    NSImage *image = [[NSImage alloc] initWithSize:NSMakeSize(size, size)];
    [image lockFocus];

    NSRect bounds = NSMakeRect(0, 0, size, size);
    CGFloat radius = size * 0.22;
    NSBezierPath *background = [NSBezierPath bezierPathWithRoundedRect:bounds
                                                               xRadius:radius
                                                               yRadius:radius];

    NSGradient *gradient = [[NSGradient alloc] initWithStartingColor:[NSColor colorWithCalibratedRed:0.05 green:0.23 blue:0.32 alpha:1.0]
                                                         endingColor:[NSColor colorWithCalibratedRed:0.10 green:0.62 blue:0.72 alpha:1.0]];
    [gradient drawInBezierPath:background angle:90.0];

    NSColor *keyColor = [NSColor colorWithCalibratedWhite:1.0 alpha:0.92];
    [keyColor setFill];

    NSInteger columns = 5;
    NSInteger rows = 3;
    CGFloat gap = size * 0.035;
    CGFloat key = size * 0.105;
    CGFloat width = columns * key + (columns - 1) * gap;
    CGFloat height = rows * key + (rows - 1) * gap;
    CGFloat startX = (size - width) / 2.0;
    CGFloat startY = (size - height) / 2.0 - size * 0.04;

    for (NSInteger row = 0; row < rows; row++) {
        for (NSInteger column = 0; column < columns; column++) {
            CGFloat x = startX + column * (key + gap);
            CGFloat y = startY + row * (key + gap);
            NSBezierPath *keyPath = [NSBezierPath bezierPathWithRoundedRect:NSMakeRect(x, y, key, key)
                                                                    xRadius:key * 0.22
                                                                    yRadius:key * 0.22];
            [keyPath fill];
        }
    }

    NSBezierPath *beam = [NSBezierPath bezierPath];
    [beam moveToPoint:NSMakePoint(size * 0.36, size * 0.74)];
    [beam lineToPoint:NSMakePoint(size * 0.50, size * 0.88)];
    [beam lineToPoint:NSMakePoint(size * 0.64, size * 0.74)];
    [beam setLineWidth:size * 0.035];
    [[NSColor colorWithCalibratedRed:1.0 green:0.95 blue:0.58 alpha:1.0] setStroke];
    [beam stroke];

    [image unlockFocus];

    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithData:[image TIFFRepresentation]];
    NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    [png writeToFile:path atomically:YES];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            return 1;
        }

        NSString *iconset = [NSString stringWithUTF8String:argv[1]];
        [[NSFileManager defaultManager] createDirectoryAtPath:iconset
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:nil];

        NSDictionary<NSString *, NSNumber *> *sizes = @{
            @"icon_16x16.png": @16,
            @"icon_16x16@2x.png": @32,
            @"icon_32x32.png": @32,
            @"icon_32x32@2x.png": @64,
            @"icon_128x128.png": @128,
            @"icon_128x128@2x.png": @256,
            @"icon_256x256.png": @256,
            @"icon_256x256@2x.png": @512,
            @"icon_512x512.png": @512,
            @"icon_512x512@2x.png": @1024
        };

        for (NSString *filename in sizes) {
            WriteIcon([iconset stringByAppendingPathComponent:filename], sizes[filename].integerValue);
        }
    }

    return 0;
}
