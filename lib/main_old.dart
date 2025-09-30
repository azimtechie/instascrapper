import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'webview_service.dart';
import 'dart:async';
import 'dart:ui';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isAndroid) {
    await InAppWebViewController.setWebContentsDebuggingEnabled(true);
  }

  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Instagram Video Downloader',
      theme: ThemeData(
        primarySwatch: Colors.purple,
        visualDensity: VisualDensity.adaptivePlatformDensity,
      ),
      home: InstagramWebView(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class InstagramWebView extends StatefulWidget {
  const InstagramWebView({super.key});

  @override
  _InstagramWebViewState createState() => _InstagramWebViewState();
}

class _InstagramWebViewState extends State<InstagramWebView> with WidgetsBindingObserver {
  final WebViewService _webViewService = WebViewService();
  String currentPageUrl = '';
  bool isLoading = true;
  Timer? _reinjectionTimer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _webViewService.dispose();
    _reinjectionTimer?.cancel();
    super.dispose();
  }


  void _startPeriodicReinjection() {
    _reinjectionTimer?.cancel();
    _reinjectionTimer = Timer.periodic(Duration(seconds: 3), (timer) async {
      if (!isLoading && currentPageUrl.contains('instagram.com')) {
        await _webViewService.injectDownloadButton();
      }
    });
  }

  void _stopPeriodicReinjection() {
    _reinjectionTimer?.cancel();
  }

  /// Handles download request from JavaScript - Now fully automated
  Future<void> _handleDownloadRequest(Map<String, dynamic> data) async {
    print('🎬 Download requested: $data');
    String? buttonId = data['buttonId'];
    
    try {
      // Update button to show "Getting Link..." state
      if (buttonId != null) {
        await _webViewService.controller.evaluateJavascript(source: '''
          var btn = document.getElementById('$buttonId');
          if (btn) {
            btn.innerHTML = '🔗';
            btn.style.background = 'linear-gradient(45deg, #2196F3, #1976D2)';
          }
        ''');
      }
      
      // Small delay to let share popup appear
      await Future.delayed(Duration(milliseconds: 1500));
      
      // Get the share link using automated method
      String? shareLink = await _webViewService.extractShareLink();
      
      if (shareLink != null && shareLink.isNotEmpty) {
        print('✅ Share link extracted: $shareLink');
        
        // Update button to show "Downloading..." state
        if (buttonId != null) {
          await _webViewService.controller.evaluateJavascript(source: '''
            var btn = document.getElementById('$buttonId');
            if (btn) {
              btn.innerHTML = '⬇️';
              btn.style.background = 'linear-gradient(45deg, #FF9800, #F57C00)';
            }
          ''');
        }
        
        // Close the share popup
        await _webViewService.closeSharePopup();
        await Future.delayed(Duration(milliseconds: 500));
        
        // Download the video silently
        await _webViewService.downloadVideo(shareLink);
        print('✅ Download process completed');
        
        // Update button to show success
        if (buttonId != null) {
          await _webViewService.controller.evaluateJavascript(source: '''
            var btn = document.getElementById('$buttonId');
            if (btn) {
              btn.innerHTML = '✅';
              btn.disabled = false;
              btn.style.background = 'linear-gradient(45deg, #4CAF50, #45a049)';
              btn.style.animation = 'none';
              btn.style.transform = 'scale(1)';
              
              setTimeout(() => {
                btn.innerHTML = '⬇️';
                btn.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
              }, 3000);
            }
          ''');
        }
        
      } else {
        print('❌ Could not get share link');
        throw Exception('Could not extract share link');
      }
      
    } catch (e) {
      print('❌ Download failed: $e');
      
      // Update button to show error
      if (buttonId != null) {
        await _webViewService.controller.evaluateJavascript(source: '''
          var btn = document.getElementById('$buttonId');
          if (btn) {
            btn.innerHTML = '❌';
            btn.disabled = false;
            btn.style.background = 'linear-gradient(45deg, #f44336, #d32f2f)';
            btn.style.animation = 'none';
            btn.style.transform = 'scale(1)';
            
            setTimeout(() => {
              btn.innerHTML = '⬇️';
              btn.style.background = 'linear-gradient(45deg, #833ab4, #fd1d1d, #fcb045)';
            }, 3000);
          }
        ''');
      }
      
      // Show error to user (you could add a toast/snackbar here)
      print('📱 Error details: $e');
    }
  }

  /// Handles download error from JavaScript
  void _handleDownloadError(Map<String, dynamic> data) {
    print('❌ Download error: $data');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Header with title and URL bar
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 4,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Text(
                    'Instagram Downloader',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  SizedBox(height: 8),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey[300]!),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.language, color: Colors.grey[600], size: 16),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            currentPageUrl.isNotEmpty 
                              ? Uri.parse(currentPageUrl).host 
                              : 'instagram.com',
                            style: TextStyle(
                              color: Colors.grey[700],
                              fontSize: 14,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isLoading)
                          SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor: AlwaysStoppedAnimation<Color>(Colors.blue),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            
            // WebView taking remaining space
            Expanded(
              child: InAppWebView(
                initialUrlRequest: URLRequest(url: WebUri("https://www.instagram.com/")),
                initialSettings: InAppWebViewSettings(
                  javaScriptEnabled: true,
                  domStorageEnabled: true,
                  databaseEnabled: true,
                  userAgent: "Mozilla/5.0 (Linux; Android 10; SM-G981B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/80.0.3987.162 Mobile Safari/537.36",
                  useHybridComposition: true,
                  allowsInlineMediaPlayback: true,
                  mediaPlaybackRequiresUserGesture: false,
                ),
                onWebViewCreated: (InAppWebViewController controller) {
                  _webViewService.setController(controller);
                  
                  // Add download request handler - now fully automated
                  controller.addJavaScriptHandler(
                    handlerName: 'downloadRequested',
                    callback: (args) async {
                      if (args.isNotEmpty) {
                        await _handleDownloadRequest(Map<String, dynamic>.from(args[0]));
                      }
                    },
                  );
                  
                  // Add download error handler
                  controller.addJavaScriptHandler(
                    handlerName: 'downloadError',
                    callback: (args) {
                      if (args.isNotEmpty) {
                        _handleDownloadError(Map<String, dynamic>.from(args[0]));
                      }
                    },
                  );
                  
                  // Add scroll handler to reinject buttons when user scrolls
                  controller.addJavaScriptHandler(
                    handlerName: 'scrollHandler',
                    callback: (args) async {
                      // Reinject download buttons after a short delay
                      await Future.delayed(Duration(milliseconds: 500));
                      await _webViewService.injectDownloadButton();
                    },
                  );
                },
                onLoadStart: (InAppWebViewController controller, WebUri? url) {
                  setState(() {
                    currentPageUrl = url?.toString() ?? '';
                    isLoading = true;
                  });
                  _webViewService.updateCurrentUrl(currentPageUrl);
                  _stopPeriodicReinjection();
                  print('📄 Page started: ${Uri.parse(currentPageUrl).host}');
                },
                onLoadStop: (InAppWebViewController controller, WebUri? url) async {
                  setState(() {
                    currentPageUrl = url?.toString() ?? '';
                    isLoading = false;
                  });
                  _webViewService.updateCurrentUrl(currentPageUrl);
                  print('✅ Page finished loading: ${Uri.parse(currentPageUrl).host}');
                  
                  // Initial injection after page loads
                  await Future.delayed(Duration(milliseconds: 1500));
                  await _webViewService.injectDownloadButton();
                  
                  // Set up scroll detection
                  await controller.evaluateJavascript(source: '''
                    let lastScrollTop = 0;
                    let scrollTimeout;
                    
                    window.addEventListener('scroll', function() {
                      clearTimeout(scrollTimeout);
                      scrollTimeout = setTimeout(function() {
                        const scrollTop = window.pageYOffset || document.documentElement.scrollTop;
                        if (Math.abs(scrollTop - lastScrollTop) > 100) {
                          window.flutter_inappwebview.callHandler('scrollHandler');
                          lastScrollTop = scrollTop;
                        }
                      }, 300);
                    }, true);
                    
                    // Also listen for DOM changes (when Instagram loads new content)
                    const observer = new MutationObserver(function(mutations) {
                      let hasNewPosts = false;
                      mutations.forEach(function(mutation) {
                        if (mutation.addedNodes.length > 0) {
                          mutation.addedNodes.forEach(function(node) {
                            if (node.nodeType === 1 && (
                              node.querySelector && (
                                node.querySelector('article') || 
                                node.querySelector('[role="button"]') ||
                                node.matches && node.matches('article')
                              )
                            )) {
                              hasNewPosts = true;
                            }
                          });
                        }
                      });
                      
                      if (hasNewPosts) {
                        setTimeout(function() {
                          window.flutter_inappwebview.callHandler('scrollHandler');
                        }, 1000);
                      }
                    });
                    
                    observer.observe(document.body, {
                      childList: true,
                      subtree: true
                    });
                  ''');
                  
                  // Start periodic reinjection as backup
                  _startPeriodicReinjection();
                },
                onProgressChanged: (InAppWebViewController controller, int progress) {
                  // You can update a progress bar here if needed
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
