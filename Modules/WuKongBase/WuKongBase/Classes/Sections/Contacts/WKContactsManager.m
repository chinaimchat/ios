//
//  WKContactsManager.m
//  Pods
//
//  Created by tt on 2020/1/4.
//

#import "WKContactsManager.h"
#import <WuKongIMSDK/WuKongIMSDK.h>
#import "WKConstant.h"
#import "WKApp.h"
#import "WKFriendRequestDB.h"
#import "WKLogs.h"
#import "WKAvatarUtil.h"
#import "WuKongBase.h"
#import "WKSyncService.h"
#import "WKMySettingManager.h"
#import <UserNotifications/UserNotifications.h>
@interface WKContactsManager ()<WKChatManagerDelegate,WKCMDManagerDelegate>
/**
 *  用来存储所有添加j过的delegate
 *  NSHashTable 与 NSMutableSet相似，但NSHashTable可以持有元素的弱引用，而且在对象被销毁后能正确地将其移除。
 */
@property (strong, nonatomic) NSHashTable  *delegates;
/**
 *  delegateLock 用于给delegate的操作加锁，防止多线程同时调用
 */
@property (strong, nonatomic) NSLock  *delegateLock;

@end

@implementation WKContactsManager

- (void)showFriendRequestNotificationIfNeed:(WKFriendRequestDBModel *)model {
    if (!model) {
        return;
    }
    if (![WKMySettingManager shared].newMsgNotice) {
        return;
    }
    UIApplicationState state = [UIApplication sharedApplication].applicationState;
    if (state == UIApplicationStateActive) {
        return;
    }
    NSString *title = model.name.length > 0 ? model.name : LLang(@"好友申请");
    NSString *body = LLang(@"请求添加你为好友");
    NSInteger totalBadge = [UIApplication sharedApplication].applicationIconBadgeNumber;
    if (@available(iOS 10.0, *)) {
        UNMutableNotificationContent *notifContent = [[UNMutableNotificationContent alloc] init];
        notifContent.badge = @(totalBadge + 1);
        notifContent.title = title;
        notifContent.body = body;
        notifContent.sound = [UNNotificationSound defaultSound];
        NSString *identifier = [NSString stringWithFormat:@"friend_request_%@_%@", model.uid ?: @"", model.token ?: @""];
        UNNotificationRequest *request = [UNNotificationRequest requestWithIdentifier:identifier content:notifContent trigger:nil];
        [[UNUserNotificationCenter currentNotificationCenter] addNotificationRequest:request withCompletionHandler:nil];
    } else {
        UILocalNotification *localNotification = [[UILocalNotification alloc] init];
        localNotification.alertBody = body;
        localNotification.applicationIconBadgeNumber = totalBadge + 1;
        [[UIApplication sharedApplication] scheduleLocalNotification:localNotification];
    }
}

static WKContactsManager *_instance;
+ (id)allocWithZone:(NSZone *)zone
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _instance = [super allocWithZone:zone];
    });
    return _instance;
}
+ (WKContactsManager *)shared
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        _instance = [[self alloc] init];
        [[WKSDK shared].cmdManager addDelegate:_instance];
    });
    return _instance;
}

- (void)dealloc {
    // 因为是单利的 虽然这里不会执行 但是流程还是要走的
    [[WKSDK shared].cmdManager removeDelegate:self];
}


#pragma mark - WKCMDManagerDelegate

- (void)cmdManager:(WKCMDManager *)manager onCMD:(WKCMDModel *)model {
    [self handleCMD:model.cmd param:model.param];
}


-(void) handleCMD:(WKMessage*)message {
    WKCMDContent *cmdContent = (WKCMDContent*)message.content;
    NSString *cmd = cmdContent.cmd;
    [self handleCMD:cmd param:cmdContent.param];
   
}

-(void) handleCMD:(NSString*)cmd param:(NSDictionary*)param {
    if([cmd isEqualToString:@"friendRequest"]) { // 好友请求
        [self handleFriendRequest:param];
    }else if ([cmd isEqualToString:@"friendAccept"]) { // 接受好友请求
        [self handleFriendAccepted:param];
    }else if ([cmd isEqualToString:@"friendDeleted"]) { // 被好友删除
        [self handleFriendDeleted:param];
    }
}

// 处理好友请求
-(void) handleFriendRequest:(NSDictionary*)param {
    if(param) {
        WKFriendRequestDBModel *requestModel = [WKFriendRequestDBModel new];
        requestModel.uid = param[@"apply_uid"];
        requestModel.name = param[@"apply_name"]?:@"";
        requestModel.avatar =param[@"apply_avatar"]?:@"";
        if([requestModel.avatar isEqualToString:@""]) {
            requestModel.avatar = [WKAvatarUtil getAvatar:requestModel.uid];
        }
        requestModel.remark = param[@"remark"]?:@"";
        requestModel.token = param[@"token"]?:@"";
        requestModel.status = WKFriendRequestStatusWaitSure;
        requestModel.readed = false;
        BOOL isNewRequest = [[WKFriendRequestDB shared] addFriendRequest:requestModel];
        if(isNewRequest) {
            [self showFriendRequestNotificationIfNeed:requestModel];
            [self callLastFriendRequestDelegate:requestModel];
        }
        [self callFriendRequestUnreadCountDelegate:[[WKFriendRequestDB shared] getFriendRequestUnreadCount]];
    }
}

// 好友接受邀请
/**
 {"content":"你们已经是好友了，可以愉快的聊天了！","sure_name":"赵一","sure_uid":"748c5be0761a45af82fe77af8d0fd567","to_uid":"00abc9c07a87437aa7b41b082c3f13c0","type":1004}
 **/
-(void) handleFriendAccepted:(NSDictionary*)param {
    NSMutableDictionary *normalized = [NSMutableDictionary dictionaryWithDictionary:param ?: @{}];
    NSString *fromUid = normalized[@"from_uid"];
    if (![fromUid isKindOfClass:[NSString class]] || fromUid.length == 0) {
        id sure = normalized[@"sure_uid"];
        if ([sure isKindOfClass:[NSString class]] && [(NSString *)sure length] > 0) {
            normalized[@"from_uid"] = sure;
        }
    }
    [self callFriendAcceptedDelegate:normalized];
}
// 被好友删除
-(void) handleFriendDeleted:(NSDictionary*)param {
    NSString *uid = param[@"uid"];
    if(!uid || [uid isEqualToString:@""]) {
        return;
    }
    WKChannel *channel = [[WKChannel alloc] initWith:uid channelType:WK_PERSON];
    // 删除频道
    [[WKSDK shared].channelManager deleteChannelInfo:channel];
    // ---------- 会话和对应的消息 ----------
    // 删除最近会话
    [[WKSDK shared].conversationManager deleteConversation:channel];
    // 清除会话的消息
    [[WKMessageManager shared] clearMessages:channel];
    // 同步联系人
    [[WKSyncService shared] syncContacts:nil];
    
}


-(int) getFriendRequestUnreadCount {
    return [[WKFriendRequestDB shared] getFriendRequestUnreadCount];
}

-(void) markAllFriendRequestToReaded {
    [[WKFriendRequestDB shared] markAllFriendRequestToReaded];
    [self callFriendRequestUnreadCountDelegate:[[WKFriendRequestDB shared] getFriendRequestUnreadCount]];
}

-(void) updateFriendRequestStatus:(NSString*)uid status:(WKFriendRequestStatus)status {
    [[WKFriendRequestDB shared] updateFriendRequestStatus:uid status:status];
}

-(NSArray<WKFriendRequestDBModel*>*) getAllFriendRequest {
    return [[WKFriendRequestDB shared] getAllFriendRequest];
}

- (NSLock *)delegateLock {
    if (_delegateLock == nil) {
        _delegateLock = [[NSLock alloc] init];
    }
    return _delegateLock;
}

-(NSHashTable*) delegates {
    if (_delegates == nil) {
        _delegates = [NSHashTable hashTableWithOptions:NSPointerFunctionsWeakMemory];
    }
    return _delegates;
}

- (void)callLastFriendRequestDelegate:(WKFriendRequestDBModel*)model {
    [self.delegateLock lock];
    for (id delegate in self.delegates) {//遍历delegates ，call delegate
        if ([delegate respondsToSelector:@selector(contactsManager:lastFriendRequest:)]) {
            __weak typeof(self) weakSelf = self;
            [delegate contactsManager:weakSelf lastFriendRequest:model];
        }
    }
    [self.delegateLock unlock];
}
- (void)callFriendAcceptedDelegate:(NSDictionary*)param {
    [self.delegateLock lock];
    for (id delegate in self.delegates) {//遍历delegates ，call delegate
        if ([delegate respondsToSelector:@selector(contactsManager:friendAccepted:)]) {
            __weak typeof(self) weakSelf = self;
            [delegate contactsManager:weakSelf friendAccepted:param];
        }
    }
    [self.delegateLock unlock];
}


- (void)callFriendRequestUnreadCountDelegate:(int)unreadCount {
    [self.delegateLock lock];
    for (id delegate in self.delegates) {//遍历delegates ，call delegate
        if ([delegate respondsToSelector:@selector(contactsManager:friendRequestUnreadCount:)]) {
            __weak typeof(self) weakSelf = self;
            [delegate contactsManager:weakSelf friendRequestUnreadCount:unreadCount];
        }
    }
    [self.delegateLock unlock];
}



-(void) addDelegate:(id<WKContactsManagerDelegate>) delegate{
    [self.delegateLock lock];//防止多线程同时调用
    [self.delegates addObject:delegate];
    [self.delegateLock unlock];
}
- (void)removeDelegate:(id<WKContactsManagerDelegate>) delegate {
    [self.delegateLock lock];//防止多线程同时调用
    [self.delegates removeObject:delegate];
    [self.delegateLock unlock];
}


@end
