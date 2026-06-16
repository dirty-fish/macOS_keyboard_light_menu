#import <Foundation/Foundation.h>

@interface KeyboardBacklightController : NSObject
@property(nonatomic, readonly) double brightness;
@property(nonatomic, readonly) BOOL autoBrightnessEnabled;
@property(nonatomic, readonly) BOOL available;
- (void)setBrightness:(double)value;
- (void)setAutoBrightnessEnabled:(BOOL)enabled;
- (void)restoreAutoBrightness;
@end
