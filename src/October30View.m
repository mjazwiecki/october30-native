#import <ScreenSaver/ScreenSaver.h>
#import <WebKit/WebKit.h>

// Modern rebuild of the October30 screen saver host: shows the bundled
// html/index.html in a WKWebView. Built arm64-only so it loads in the native saver host, not under Rosetta.

@interface October30WebView : WKWebView
@end

@implementation October30WebView
// Let all events fall through so the system can dismiss the saver.
- (NSView *)hitTest:(NSPoint)point { return nil; }
- (BOOL)acceptsFirstResponder { return NO; }
@end

// Serves the bundled html folder over a custom scheme. Loaded from file://,
// WebKit treats the images as cross-origin and WebGL refuses them as
// textures, which turns every transition black.
@interface October30SchemeHandler : NSObject <WKURLSchemeHandler>
@property (nonatomic, copy) NSString *root;
@end

@implementation October30SchemeHandler

- (void)webView:(WKWebView *)webView startURLSchemeTask:(id<WKURLSchemeTask>)task {
    NSURL *url = task.request.URL;
    NSString *path = [[self.root stringByAppendingPathComponent:url.path] stringByStandardizingPath];
    NSData *data = [path hasPrefix:self.root] ? [NSData dataWithContentsOfFile:path] : nil;
    if (!data) {
        [task didFailWithError:[NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorFileDoesNotExist userInfo:nil]];
        return;
    }
    NSDictionary *types = @{ @"html": @"text/html", @"css": @"text/css", @"js": @"text/javascript",
                             @"png": @"image/png", @"jpg": @"image/jpeg" };
    NSString *type = types[path.pathExtension.lowercaseString] ?: @"application/octet-stream";
    NSHTTPURLResponse *response = [[NSHTTPURLResponse alloc] initWithURL:url statusCode:200 HTTPVersion:@"HTTP/1.1"
        headerFields:@{ @"Content-Type": type, @"Content-Length": @(data.length).stringValue }];
    [task didReceiveResponse:response];
    [task didReceiveData:data];
    [task didFinish];
}

- (void)webView:(WKWebView *)webView stopURLSchemeTask:(id<WKURLSchemeTask>)task {}

@end

@interface October30View : ScreenSaverView
@property (nonatomic, strong) WKWebView *webView;
@end

@implementation October30View

- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)isPreview {
    self = [super initWithFrame:frame isPreview:isPreview];
    if (!self) return nil;

    self.wantsLayer = YES;
    self.layer.backgroundColor = [NSColor colorWithWhite:0.973 alpha:1].CGColor;

    WKWebViewConfiguration *config = [WKWebViewConfiguration new];
    config.suppressesIncrementalRendering = YES;
    October30SchemeHandler *handler = [October30SchemeHandler new];
    handler.root = [[NSBundle bundleForClass:[self class]].resourcePath stringByAppendingPathComponent:@"html"];
    [config setURLSchemeHandler:handler forURLScheme:@"october30"];
    _webView = [[October30WebView alloc] initWithFrame:self.bounds configuration:config];
    _webView.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    [self addSubview:_webView];

    // The legacy saver host's window always reports itself as occluded, so
    // WebKit treats the page as hidden and suspends it (blank screen).
    SEL occlusion = NSSelectorFromString(@"_setWindowOcclusionDetectionEnabled:");
    if ([_webView respondsToSelector:occlusion]) {
        ((void (*)(id, SEL, BOOL))[_webView methodForSelector:occlusion])(_webView, occlusion, NO);
    } else {
        NSLog(@"October30: cannot disable occlusion detection");
    }

    [_webView loadRequest:[NSURLRequest requestWithURL:[NSURL URLWithString:@"october30://saver/index.html"]]];

    __weak October30View *weakSelf = self;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
        [weakSelf.webView evaluateJavaScript:@"'started=' + started + ' image=' + document.getElementById('base-image').getAttribute('src')"
                           completionHandler:^(id result, NSError *error) {
            NSLog(@"October30: %@ %@", result, error ?: @"");
        }];
    });

    if (!isPreview) {
        // macOS 14+ never tears down legacy savers after dismissal; without
        // this the WebGL animation keeps running in the background.
        [[NSDistributedNotificationCenter defaultCenter]
            addObserver:self
               selector:@selector(saverWillStop:)
                   name:@"com.apple.screensaver.willstop"
                 object:nil];
    }
    return self;
}

- (void)saverWillStop:(NSNotification *)note {
    exit(0);
}

- (void)dealloc {
    [[NSDistributedNotificationCenter defaultCenter] removeObserver:self];
}

- (BOOL)hasConfigureSheet { return NO; }
- (NSWindow *)configureSheet { return nil; }

@end
