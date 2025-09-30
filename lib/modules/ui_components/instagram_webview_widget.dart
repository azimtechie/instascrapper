import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:test_project1/modules/automation/instagram_controller.dart';

/// Enhanced Instagram WebView widget with direct URL interception
/// This replaces the old webview building method with a cleaner approach
class InstagramWebViewWidget extends StatelessWidget {
  final InstagramController controller;

  const InstagramWebViewWidget({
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

        // Add JavaScript handler for download requests
        webviewController.addJavaScriptHandler(
          handlerName: 'downloadMedia',
          callback: (args) async {
            debugPrint('🎯 ========== DOWNLOAD HANDLER TRIGGERED ==========');
            debugPrint('📥 Download handler called at ${DateTime.now()}');
            debugPrint('Args received: $args');
            debugPrint('Args length: ${args.length}');
            debugPrint('Args types: ${args.map((e) => e.runtimeType).toList()}');

            if (args.length < 3) {
              debugPrint('⚠️ Not enough arguments passed to downloadMedia. Expected 3, got ${args.length}');
              debugPrint('Args: $args');
              return 'ERROR: Not enough arguments';
            }

            final mediaId = args[0]?.toString() ?? '';
            final mediaUrl = args[1]?.toString() ?? '';
            final mediaType = args[2]?.toString() ?? '';

            debugPrint('📋 Parsed parameters:');
            debugPrint('   Media ID: $mediaId');
            debugPrint('   Media URL: $mediaUrl');
            debugPrint('   Media Type: $mediaType');
            debugPrint('   URL Length: ${mediaUrl.length}');
            debugPrint('   URL Valid: ${Uri.tryParse(mediaUrl) != null}');

            if (mediaUrl != 'no_url' && mediaUrl.isNotEmpty) {
              if (mediaType == 'video') {
                debugPrint('🎥 Processing video download');
                debugPrint('📋 Media ID: $mediaId');
                debugPrint('🔗 Media URL: ${mediaUrl.length > 50 ? '${mediaUrl.substring(0, 50)}...' : mediaUrl}');
                
                controller.downloadVideo(mediaUrl).then((_) {
                  debugPrint('✅ Video download completed successfully');
                  _showSnackbar(context, "Success", "Video download started!");
                }).catchError((error) {
                  debugPrint('❌ Video download error: $error');
                  _showSnackbar(context, "Download Error", "Failed to download video: $error");
                });
                return 'Download initiated for video: $mediaId';
              } else if (mediaType == 'image') {
                debugPrint('🖼️ Processing image download: $mediaUrl');
                controller.showImageDownloadBottomSheet(context).catchError((error) {
                  debugPrint('❌ Image download error: $error');
                  _showSnackbar(context, "Download Error", "Failed to download image: $error");
                });
                return 'Image download initiated for: $mediaId';
              }
            } else {
              debugPrint('❌ No valid URL provided for $mediaType');
              debugPrint('📋 Received - ID: $mediaId, URL: $mediaUrl, Type: $mediaType');
              _showSnackbar(context, "Oops", "No $mediaType URL found for download");
              return 'ERROR: No valid URL provided';
            }
            
            debugPrint('🎯 ========== DOWNLOAD HANDLER COMPLETED ==========');
            return 'Handler completed';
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
      onLoadResource: (loadcontroller, resource) async {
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
        await Future.delayed(const Duration(milliseconds: 500));
        await controller.injectDownloadButton();
      },
      onReceivedError: (controller, request, error) {
        debugPrint("WebView Error: ${error.description}");
      },
    );
  }

  void _showSnackbar(BuildContext context, String title, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title: $message'),
        backgroundColor: Colors.red,
        duration: Duration(seconds: 3),
      ),
    );
  }
}