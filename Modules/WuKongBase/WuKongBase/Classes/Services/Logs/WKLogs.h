//
//  ViewController.h
//  TalkClient3
//
//  Created by tt on 2018/9/3.
//  Copyright © 2018年 aiti. All rights reserved.
//
#import <CocoaLumberjack/CocoaLumberjack.h>
#import <UIKit/UIKit.h>

// 日志等级
static  DDLogLevel ddLogLevel = DDLogLevelAll;

@interface WKLogsManager : NSObject

+(void) setup:(nullable NSString*)logsDirectory;

@end

// Production diagnostics must not include message bodies, URLs or credentials.
#if DEBUG
    #define WKLogInfo(fmt,...) NSLog(fmt,##__VA_ARGS__)
    #define WKLogDebug(fmt,...) NSLog(fmt,##__VA_ARGS__)
    #define WKLogError(fmt,...) NSLog(fmt,##__VA_ARGS__)
    #define WKLogWarn(fmt,...) NSLog(fmt,##__VA_ARGS__)
#else
    #define WKLogInfo(...) do {} while (0)
    #define WKLogDebug(...) do {} while (0)
    #define WKLogError(...) do {} while (0)
    #define WKLogWarn(...) do {} while (0)
#endif
