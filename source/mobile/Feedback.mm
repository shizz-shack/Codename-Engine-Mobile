#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

extern "C" void cneImpact(double intensity, int duration) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (@available(iOS 10.0, *)) {
            static UIImpactFeedbackGenerator *light;
            static UIImpactFeedbackGenerator *medium;
            static UIImpactFeedbackGenerator *heavy;
            if (!light) {
                light = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
                medium = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleMedium];
                heavy = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy];
            }
            UIImpactFeedbackGenerator *effect = duration >= 100 || intensity >= 0.8 ? heavy : intensity >= 0.5 ? medium : light;
            if (@available(iOS 13.0, *)) {
                [effect impactOccurredWithIntensity:intensity];
            } else {
                [effect impactOccurred];
            }
            [effect prepare];
        }
    });
}

extern "C" double cneSafeInset(int edge) {
    if (![NSThread isMainThread]) return 0;
    if (@available(iOS 11.0, *)) {
        UIWindow *active = nil;
        if (@available(iOS 13.0, *)) {
            for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
                if (![scene isKindOfClass:[UIWindowScene class]] || scene.activationState != UISceneActivationStateForegroundActive) continue;
                for (UIWindow *window in ((UIWindowScene *)scene).windows)
                    if (window.isKeyWindow) { active = window; break; }
                if (active) break;
            }
        } else {
            active = UIApplication.sharedApplication.keyWindow;
        }
        if (!active || active.bounds.size.width <= 0 || active.bounds.size.height <= 0) return 0;
        UIEdgeInsets insets = active.safeAreaInsets;
        if (edge == 0 || edge == 2) return (edge == 0 ? insets.left : insets.right) / active.bounds.size.width;
        return (edge == 1 ? insets.top : insets.bottom) / active.bounds.size.height;
    }
    return 0;
}
