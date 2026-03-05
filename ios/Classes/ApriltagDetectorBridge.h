#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface ApriltagMarkerResult : NSObject
@property (nonatomic, assign) int id;
@property (nonatomic, copy) NSString *answer;
@property (nonatomic, assign) double rotation;
@property (nonatomic, assign) double confidence;
@property (nonatomic, assign) double x;
@property (nonatomic, assign) double y;
@end

@interface ApriltagDetectorBridge : NSObject
- (BOOL)initialize;
- (NSArray<ApriltagMarkerResult *> *)detectInGrayImage:(uint8_t *)grayData
                                                 width:(int)width
                                                height:(int)height;
@end

NS_ASSUME_NONNULL_END
