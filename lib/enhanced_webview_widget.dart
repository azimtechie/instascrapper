import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'enhanced_instagram_controller.dart';

/// Enhanced WebView widget with proper video-URL matching
class EnhancedInstagramWebView extends StatelessWidget {
  final InstagramWebviewController controller;

  const EnhancedInstagramWebView({
    super.key,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    return InAppWebView(
      key: controller.webViewKey,
      initialUrlRequest: URLRequest(url: WebUri(controller.instagramUrl)),
      onWebViewCreated: (webviewController) {
        controller.setWebViewController(webviewController);

        // Enhanced download handler with proper video-URL matching
        webviewController.addJavaScriptHandler(
          handlerName: 'downloadMedia',
          callback: (args) async {
            debugPrint('📥 Download handler called');
            debugPrint('Args received: $args');
            debugPrint('Args length: ${args.length}');

            if (args.length < 3) {
              debugPrint('⚠️ Not enough arguments. Expected 3, got ${args.length}');
              _showSnackbar(context, "Error", "Invalid download request");
              return;
            }

            final mediaId = args[0]?.toString() ?? '';
            final mediaUrl = args[1]?.toString() ?? '';
            final mediaType = args[2]?.toString() ?? '';

            debugPrint('📋 Download parameters:');
            debugPrint('   Media ID: $mediaId');
            debugPrint('   Media URL: ${mediaUrl.length > 100 ? '${mediaUrl.substring(0, 100)}...' : mediaUrl}');
            debugPrint('   Media Type: $mediaType');

            if (mediaUrl.isEmpty || mediaUrl == 'no_url' || mediaUrl == 'NO URL') {
              debugPrint('❌ No valid URL provided');
              _showSnackbar(context, "Error", "Video URL not found. Please try again.");
              return;
            }

            try {
              if (mediaType == 'video') {
                debugPrint('🎥 Starting video download process...');
                await controller.showVideoDownloadBottomSheet(mediaId, mediaUrl);
                _showSnackbar(context, "Success", "Download started!");
              } else if (mediaType == 'image') {
                debugPrint('🖼️ Starting image download process...');
                await controller.showImageDownloadBottomSheet(mediaUrl);
                _showSnackbar(context, "Success", "Image download started!");
              } else {
                debugPrint('❓ Unknown media type: $mediaType');
                _showSnackbar(context, "Error", "Unsupported media type: $mediaType");
              }
            } catch (e) {
              debugPrint('❌ Download error: $e');
              _showSnackbar(context, "Download Failed", e.toString());
            }
          },
        );
      },
      initialSettings: InAppWebViewSettings(
        javaScriptEnabled: true,
        userAgent: 'Mozilla/5.0 (Linux; Android 12; SM-G973F) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Mobile Safari/537.36',

        // Media settings - optimized to prevent MediaCodec issues
        mediaPlaybackRequiresUserGesture: false,
        allowsInlineMediaPlayback: true,
        allowsPictureInPictureMediaPlayback: false,
        allowsAirPlayForMediaPlayback: false,

        // Performance settings
        hardwareAcceleration: true,
        useHybridComposition: true,
        cacheEnabled: true,
        clearCache: false,

        // Request interception - CRITICAL for URL capturing
        useShouldInterceptAjaxRequest: true,
        useShouldInterceptRequest: true,
        useShouldInterceptFetchRequest: true,

        // UI settings
        supportZoom: false,
        builtInZoomControls: false,
        displayZoomControls: false,
        verticalScrollBarEnabled: true,
        horizontalScrollBarEnabled: true,
        transparentBackground: false,

        // Security and access
        geolocationEnabled: false,
        allowFileAccess: true,
        allowFileAccessFromFileURLs: true,
        allowUniversalAccessFromFileURLs: false,
        thirdPartyCookiesEnabled: true, // Enable for Instagram login

        // Storage
        domStorageEnabled: true,
        databaseEnabled: true,

        // Content settings
        mixedContentMode: MixedContentMode.MIXED_CONTENT_COMPATIBILITY_MODE,
        minimumFontSize: 8,
        defaultFontSize: 16,

        // Resource loading - ESSENTIAL for intercepting video URLs
        useOnLoadResource: true,
        resourceCustomSchemes: [],
      ),
      onLoadResource: (loadController, resource) async {
        try {
          await controller.onResourceLoad(resource);
        } catch (e) {
          debugPrint('Resource load error: $e');
        }
      },
      onProgressChanged: (webController, progress) {
        controller.updateProgress(progress / 100.0);
      },
      onLoadStop: (stopController, url) async {
        debugPrint("✅ Page loading finished: $url");
        await Future.delayed(const Duration(milliseconds: 1000)); // Increased delay
        await controller.injectDownloadButton();
        debugPrint("🔄 Download buttons injected");
      },
      onReceivedError: (webController, request, error) {
        debugPrint("WebView Error: ${error.description}");
      },
      onConsoleMessage: (webController, consoleMessage) {
        // Log JavaScript console messages for debugging
        debugPrint("JS Console: ${consoleMessage.message}");
      },
    );
  }

  void _showSnackbar(BuildContext context, String title, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
        backgroundColor: title.toLowerCase().contains('success') 
          ? Colors.green 
          : (title.toLowerCase().contains('error') || title.toLowerCase().contains('failed'))
            ? Colors.red 
            : Colors.blue,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}