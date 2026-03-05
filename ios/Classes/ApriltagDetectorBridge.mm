#import "ApriltagDetectorBridge.h"
#import <opencv2/opencv.hpp>
#import <opencv2/aruco.hpp>

@implementation ApriltagMarkerResult
@end

@implementation ApriltagDetectorBridge {
    cv::Ptr<cv::aruco::Dictionary> _dictionary;
    cv::Ptr<cv::aruco::DetectorParameters> _params;
    BOOL _initialized;
}

- (BOOL)initialize {
    if (_initialized) return YES;
    @try {
        _dictionary = cv::aruco::getPredefinedDictionary(cv::aruco::DICT_APRILTAG_36h11);
        _params = cv::aruco::DetectorParameters::create();
        _initialized = YES;
        return YES;
    } @catch (...) {
        return NO;
    }
}

static NSString *rotationToAnswer(double degrees) {
    if (degrees < 0) degrees += 360;
    if (degrees >= 360) degrees -= 360;
    if (degrees >= 315 || degrees < 45) return @"A";
    if (degrees >= 45 && degrees < 135) return @"B";
    if (degrees >= 135 && degrees < 225) return @"C";
    if (degrees >= 225 && degrees < 315) return @"D";
    return @"A";
}

- (NSArray<ApriltagMarkerResult *> *)detectInGrayImage:(uint8_t *)grayData
                                                 width:(int)width
                                                height:(int)height {
    if (!_initialized || !grayData) return @[];
    NSMutableArray<ApriltagMarkerResult *> *results = [NSMutableArray array];
    @try {
        cv::Mat gray(height, width, CV_8UC1, grayData);
        std::vector<int> ids;
        std::vector<std::vector<cv::Point2f>> corners;
        cv::aruco::detectMarkers(gray, _dictionary, corners, ids, _params);

        for (size_t i = 0; i < ids.size(); i++) {
            if (i >= corners.size()) break;
            const auto &c = corners[i];
            if (c.size() < 2) continue;

            float cx = 0, cy = 0;
            for (const auto &p : c) {
                cx += p.x;
                cy += p.y;
            }
            cx /= c.size();
            cy /= c.size();

            double angle = atan2(c[1].y - c[0].y, c[1].x - c[0].x);
            double degrees = angle * 180.0 / M_PI;
            if (degrees < 0) degrees += 360;

            double area = 0.5 * fabs(
                c[0].x * (c[1].y - c[2].y) +
                c[1].x * (c[2].y - c[0].y) +
                c[2].x * (c[0].y - c[1].y)
            );
            double sizeFactor = fmin(1.0, area / (width * height / 50.0));
            double confidence = fmin(1.0, fmax(0.0, 0.7 + 0.3 * sizeFactor));

            if (confidence < 0.5 || area < 100) continue;

            ApriltagMarkerResult *r = [ApriltagMarkerResult new];
            r.id = ids[i];
            r.answer = rotationToAnswer(degrees);
            r.rotation = degrees;
            r.confidence = confidence;
            r.x = fmin(1.0, fmax(0.0, cx / width));
            r.y = fmin(1.0, fmax(0.0, cy / height));
            [results addObject:r];
        }

        [results sortUsingComparator:^NSComparisonResult(ApriltagMarkerResult *a, ApriltagMarkerResult *b) {
            return a.confidence > b.confidence ? NSOrderedAscending : NSOrderedDescending;
        }];
    } @catch (...) {
    }
    return results;
}

@end
