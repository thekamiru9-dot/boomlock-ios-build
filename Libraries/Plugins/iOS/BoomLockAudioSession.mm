#import <TargetConditionals.h>

#if TARGET_OS_IPHONE

#import <Foundation/Foundation.h>
#import <AVFoundation/AVFoundation.h>
#import <UIKit/UIKit.h>

// Süreç boyunca aktif kalacak bildirim gözlemcileri.
static id sDidFinishLaunchingObserver = nil;
static id sDidBecomeActiveObserver = nil;
static id sAudioInterruptionObserver = nil;
static id sMediaServicesResetObserver = nil;

// Ses oturumunu sessiz anahtar açıkken bile çalacak ve diğer uygulamaların müziğiyle karışacak şekilde ayarlar.
static void BoomLock_ApplyAudioSession(void)
{
    @autoreleasepool
    {
        AVAudioSession *session = [AVAudioSession sharedInstance];
        if (session == nil)
        {
            return;
        }

        AVAudioSessionCategory desiredCategory = AVAudioSessionCategoryPlayback;
        AVAudioSessionCategoryOptions desiredOptions = AVAudioSessionCategoryOptionMixWithOthers;

        NSError *error = nil;
        BOOL categoryMatches = [session.category isEqualToString:desiredCategory];
        BOOL optionsMatch = (session.categoryOptions == desiredOptions);

        // Gereksiz oturum yeniden başlatmalarını önlemek için yalnızca kategori veya seçenek farklıysa güncelle.
        if (!categoryMatches || !optionsMatch)
        {
            BOOL categoryOk = [session setCategory:desiredCategory
                                       withOptions:desiredOptions
                                             error:&error];
            if (!categoryOk)
            {
                NSLog(@"[BoomLockAudioSession] setCategory hatası: %@", error);
                error = nil;
            }
        }

        BOOL activeOk = [session setActive:YES error:&error];
        if (!activeOk)
        {
            NSLog(@"[BoomLockAudioSession] setActive hatası: %@", error);
        }
    }
}

// Yaşam döngüsü ve ses kesintisi gözlemcilerini yalnızca bir kez kaydeder.
static void BoomLock_RegisterObservers(void)
{
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        NSNotificationCenter *center = [NSNotificationCenter defaultCenter];
        NSOperationQueue *mainQueue = [NSOperationQueue mainQueue];
        AVAudioSession *session = [AVAudioSession sharedInstance];

        // Uygulama açılışında oturumu uygula.
        sDidFinishLaunchingObserver = [center addObserverForName:UIApplicationDidFinishLaunchingNotification
                                                          object:nil
                                                           queue:mainQueue
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            (void)note;
            BoomLock_ApplyAudioSession();
        }];

        // Uygulama arka plandan döndüğünde oturumu yeniden doğrula.
        sDidBecomeActiveObserver = [center addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil
                                                        queue:mainQueue
                                                   usingBlock:^(NSNotification * _Nonnull note) {
            (void)note;
            BoomLock_ApplyAudioSession();
        }];

        // Arama, Siri veya alarm gibi kesintiler bittiğinde oturumu yeniden etkinleştir.
        sAudioInterruptionObserver = [center addObserverForName:AVAudioSessionInterruptionNotification
                                                         object:session
                                                          queue:mainQueue
                                                     usingBlock:^(NSNotification * _Nonnull note) {
            NSNumber *typeNumber = note.userInfo[AVAudioSessionInterruptionTypeKey];
            if (typeNumber != nil &&
                [typeNumber unsignedIntegerValue] == AVAudioSessionInterruptionTypeEnded)
            {
                BoomLock_ApplyAudioSession();
            }
        }];

        // iOS medya servisleri sıfırlanırsa ses oturumunu otomatik yeniden kur.
        sMediaServicesResetObserver = [center addObserverForName:AVAudioSessionMediaServicesWereResetNotification
                                                          object:session
                                                           queue:mainQueue
                                                      usingBlock:^(NSNotification * _Nonnull note) {
            (void)note;
            BoomLock_ApplyAudioSession();
        }];
    });
}

// İlk C# çağrısından önce gözlemcileri kaydedip ses oturumunu ana kuyrukta başlatır.
__attribute__((constructor))
static void BoomLock_AutoInitAudioSession(void)
{
    dispatch_async(dispatch_get_main_queue(), ^{
        BoomLock_RegisterObservers();
        BoomLock_ApplyAudioSession();
    });
}

// Unity C# tarafından [DllImport("__Internal")] ile çağrılan dışa aktarılmış C sembolü.
extern "C" void BoomLock_EnsureAudioSession(void)
{
    BoomLock_RegisterObservers();
    BoomLock_ApplyAudioSession();
}

#else

extern "C" void BoomLock_EnsureAudioSession(void)
{
}

#endif
