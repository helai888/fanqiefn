#pragma once
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
// Replica keys, never a claim about the original preference names. Empty keys denote links.
static inline NSArray *fnSections(void){
    return @[
        @[@"隐藏类", @[
            @[@"",@"书城顶部导航隐藏"],
            @[@"",@"底部导航隐藏"],
            @[@"hide.storePost",@"隐藏书城发帖按钮"],
            @[@"hide.readerEarn",@"隐藏阅读页去赚更多"],
            @[@"hide.readerAudio",@"隐藏阅读页听书悬浮按钮"],
            @[@"hide.theater",@"隐藏阅读底栏改编剧场"],
            @[@"hide.rewardWidget",@"隐藏听读赚钱挂件"],
            @[@"hide.circle",@"隐藏章末圈子"],
            @[@"hide.authorNote",@"隐藏作者的话"],
            @[@"hide.discuss",@"隐藏本章讨论入口"],
            @[@"hide.circleButton",@"隐藏章末圈子按钮"],
            @[@"hide.gift",@"隐藏章末送礼物"],
            @[@"hide.latestButtons",@"隐藏最新章节三个按钮"],
            @[@"hide.commentButton",@"隐藏章末开启评论按钮"],
            @[@"hide.shelfDrama",@"隐藏书架漫剧推荐"],
            @[@"hide.shelfDuration",@"隐藏书架今日听读时长"],
            @[@"hide.shelfImport",@"隐藏书架导入本地书入口"],
            @[@"hide.quoteWidget",@"隐藏书摘小组件提醒"],
            @[@"hide.contentWidget",@"隐藏内容小组件提醒"],
            @[@"hide.profileBenefits",@"隐藏我的页福利卡片"],
            @[@"hide.profileSearch",@"隐藏我的页搜索框"],
            @[@"hide.profileSuggestions",@"隐藏我的页推荐卡片"],
            @[@"hide.profilePost",@"隐藏我的页发帖按钮"]]],
        @[@"优化类", @[
            @[@"",@"默认启动页",@"跟随 App 设置"],
            @[@"opt.read",@"阅读去广告"],
            @[@"opt.audio",@"听书去广告"],
            @[@"opt.short",@"短篇去广告"],
            @[@"opt.chapterTitle",@"返回标题固定为章节名"],
            @[@"opt.autoplay",@"关闭短剧进入自动播放"],
            @[@"opt.resume",@"屏蔽热启动广告"],
            @[@"opt.launch",@"屏蔽冷启动广告"],
            @[@"opt.feed",@"书城、短剧与评论去广告"],
            @[@"opt.promo",@"推广入口净化"],
            @[@"opt.review",@"关闭评价邀请"],
            @[@"opt.badge",@"屏蔽通知红点与提醒"]]],
        @[@"增强类", @[
            @[@"extra.export",@"导出小说文件"],
            @[@"extra.coins",@"显示真实金币数量"],
            @[@"extra.benefits",@"启动后自动领福利"],
            @[@"extra.quiet",@"福利任务静默执行"],
            @[@"extra.reward",@"强制跳过激励广告"],
            @[@"extra.doubleTap",@"双击切换自动阅读"],
            @[@"extra.duration",@"解除自动阅读广告时长限制"],
            @[@"extra.member",@"会员状态伪装"],
            @[@"extra.permission",@"通知权限伪装"]]]
    ];
}
static inline NSDictionary *fnFlagDefaults(void){
    static NSDictionary *flags;
    static dispatch_once_t once;
    dispatch_once(&once,^{
        NSMutableDictionary *d=[@{@"master":@YES} mutableCopy];
        for(NSArray *section in fnSections())for(NSArray *row in section[1]){
            NSString *key=row[0];
            if(key.length)d[key]=@NO;
        }
        flags=[d copy];
    });
    return flags;
}

// Provisional labels; bit positions and launch indices must remain stable for v3.
static inline NSArray<NSString *> *fnTopLabels(void){return @[@"推荐",@"小说",@"听书",@"短剧",@"漫画"];}
static inline NSArray<NSString *> *fnBottomLabels(void){return @[@"书城",@"短剧",@"福利",@"书架",@"我的"];}
static inline NSString *fnLaunchLabel(NSUInteger idx){
    NSArray *labels=fnBottomLabels();
    return idx && idx<=labels.count?labels[idx-1]:@"跟随 App 设置";
}
