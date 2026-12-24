#include <TargetConditionals.h>

#if TARGET_OS_IPHONE

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

static UISelectionFeedbackGenerator *sSelectionGenerator = nil;
static UIImpactFeedbackGenerator *sLightImpactGenerator = nil;
static UIImpactFeedbackGenerator *sMediumImpactGenerator = nil;
static UIImpactFeedbackGenerator *sHeavyImpactGenerator = nil;
static UIImpactFeedbackGenerator *sSoftImpactGenerator = nil;
static UIImpactFeedbackGenerator *sRigidImpactGenerator = nil;
static UINotificationFeedbackGenerator *sNotificationGenerator = nil;

static inline void BoomLock_RunOnMainThread(dispatch_block_t block) {
    if ([NSThread isMainThread]) {
        block();
    } else {
        dispatch_async(dispatch_get_main_queue(), block);
    }
}

static void BoomLock_EnsureGenerators(void) {
    if (@available(iOS 10.0, *)) {
        if (sSelectionGenerator == nil) {
            sSelectionGenerator = [[UISelectionFeedbackGenerator alloc] init];
        }
        if (sLightImpactGenerator == nil) {
            sLightImpactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
        }
        if (sMediumImpactGenerator == nil) {
            sMediumImpactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
        }
        if (sHeavyImpactGenerator == nil) {
            sHeavyImpactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
        }
        if (sSoftImpactGenerator == nil) {
            if (@available(iOS 13.0, *)) {
                sSoftImpactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleSoft];
            } else {
                sSoftImpactGenerator = sLightImpactGenerator;
            }
        }
        if (sRigidImpactGenerator == nil) {
            if (@available(iOS 13.0, *)) {
                sRigidImpactGenerator = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleRigid];
            } else {
                sRigidImpactGenerator = sMediumImpactGenerator;
            }
        }
        if (sNotificationGenerator == nil) {
            sNotificationGenerator = [[UINotificationFeedbackGenerator alloc] init];
        }
    }
}

extern "C" void BoomLock_HapticsPrepare(void) {
    if (@available(iOS 10.0, *)) {
        BoomLock_RunOnMainThread(^{
            BoomLock_EnsureGenerators();
            [sSelectionGenerator prepare];
            [sLightImpactGenerator prepare];
            [sMediumImpactGenerator prepare];
            [sHeavyImpactGenerator prepare];
            if (sSoftImpactGenerator != sLightImpactGenerator) {
                [sSoftImpactGenerator prepare];
            }
            if (sRigidImpactGenerator != sMediumImpactGenerator) {
                [sRigidImpactGenerator prepare];
            }
            [sNotificationGenerator prepare];
        });
    }
}

extern "C" void BoomLock_HapticsSelection(void) {
    if (@available(iOS 10.0, *)) {
        BoomLock_RunOnMainThread(^{
            BoomLock_EnsureGenerators();
            [sSelectionGenerator selectionChanged];
            [sSelectionGenerator prepare];
        });
    }
}

extern "C" void BoomLock_HapticsImpact(int style) {
    if (@available(iOS 10.0, *)) {
        BoomLock_RunOnMainThread(^{
            BoomLock_EnsureGenerators();
            UIImpactFeedbackGenerator *generator = nil;
            switch (style) {
                case 0:
                    generator = sLightImpactGenerator;
                    break;
                case 1:
                    generator = sMediumImpactGenerator;
                    break;
                case 2:
                    generator = sHeavyImpactGenerator;
                    break;
                case 3:
                    generator = sSoftImpactGenerator;
                    break;
                case 4:
                    generator = sRigidImpactGenerator;
                    break;
                default:
                    return;
            }

            [generator impactOccurred];
            [generator prepare];
        });
    }
}

extern "C" void BoomLock_HapticsNotification(int type) {
    if (@available(iOS 10.0, *)) {
        BoomLock_RunOnMainThread(^{
            BoomLock_EnsureGenerators();
            UINotificationFeedbackType feedbackType;
            switch (type) {
                case 0:
                    feedbackType = UINotificationFeedbackTypeSuccess;
                    break;
                case 1:
                    feedbackType = UINotificationFeedbackTypeWarning;
                    break;
                case 2:
                    feedbackType = UINotificationFeedbackTypeError;
                    break;
                default:
                    return;
            }

            [sNotificationGenerator notificationOccurred:feedbackType];
            [sNotificationGenerator prepare];
        });
    }
}

#else

extern "C" void BoomLock_HapticsPrepare(void) {}
extern "C" void BoomLock_HapticsSelection(void) {}
extern "C" void BoomLock_HapticsImpact(int style) { (void)style; }
extern "C" void BoomLock_HapticsNotification(int type) { (void)type; }

#endif
