import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:test_project1/modules/automation/instagram_controller.dart';
import 'package:test_project1/modules/ui_components/instagram_webview_widget.dart';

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
      title: 'Instagram Video Downloader Pro',
      theme: ThemeData(
        primarySwatch: Colors.purple,
        visualDensity: VisualDensity.adaptivePlatformDensity,
        useMaterial3: true,
      ),
      home: InstagramDownloaderScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class InstagramDownloaderScreen extends StatefulWidget {
  const InstagramDownloaderScreen({super.key});

  @override
  State<InstagramDownloaderScreen> createState() => _InstagramDownloaderScreenState();
}

class _InstagramDownloaderScreenState extends State<InstagramDownloaderScreen>
    with WidgetsBindingObserver {
  
  late InstagramController _controller;
  String currentPageUrl = '';
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = InstagramController();
    _setupControllerListeners();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  void _setupControllerListeners() {
    // Listen to progress changes
    _controller.progress.addListener(() {
      if (mounted) {
        setState(() {
          // Progress updates handled by the controller
        });
      }
    });
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Column(
          children: [
            // Enhanced Header
            _buildHeader(),
            
            // Progress indicator
            _buildProgressIndicator(),
            
            // WebView taking remaining space
            Expanded(
              child: InstagramWebViewWidget(
                controller: _controller,
              ),
            ),
          ],
        ),
      ),
      // Floating Action Button for manual operations
      floatingActionButton: _buildFloatingActionButton(),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF833ab4),
            Color(0xFFfd1d1d),
            Color(0xFFfcb045),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(
                Icons.video_library,
                color: Colors.white,
                size: 28,
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Instagram Downloader Pro',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    Text(
                      'Direct URL interception - No share button needed!',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.download,
                color: Colors.white,
                size: 24,
              ),
            ],
          ),
          SizedBox(height: 12),
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.language, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    currentPageUrl.isNotEmpty 
                      ? Uri.parse(currentPageUrl).host 
                      : 'instagram.com',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return SizedBox();
    // return ValueListenableBuilder<double>(
    //   valueListenable: _controller.progress,
    //   builder: (context, progress, child) {
    //     return progress > 0 && progress < 1
    //       ? LinearProgressIndicator(
    //           value: progress,
    //           backgroundColor: Colors.grey[300],
    //           valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF833ab4)),
    //         )
    //       : SizedBox.shrink();
    //   },
    // );
  }

  Widget _buildFloatingActionButton() {
    return FloatingActionButton.extended(
      onPressed: () {
        _showOptionsBottomSheet();
      },
      icon: Icon(Icons.settings),
      label: Text('Options'),
      backgroundColor: Color(0xFF833ab4),
      foregroundColor: Colors.white,
    );
  }

  void _showOptionsBottomSheet() {
    showModalBottomSheet(
      context: context,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Downloader Options',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 20),
            ListTile(
              leading: Icon(Icons.refresh, color: Color(0xFF833ab4)),
              title: Text('Reinject Download Buttons'),
              subtitle: Text('Manually add download buttons to visible videos'),
              onTap: () {
                Navigator.pop(context);
                _controller.injectDownloadButton();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Download buttons reinjected!'),
                    backgroundColor: Colors.green,
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.clear_all, color: Color(0xFF833ab4)),
              title: Text('Clear Cache'),
              subtitle: Text('Clear stored video URLs and cache'),
              onTap: () {
                Navigator.pop(context);
                _controller.clearUrls();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Cache cleared!'),
                    backgroundColor: Colors.orange,
                  ),
                );
              },
            ),
            ListTile(
              leading: Icon(Icons.info_outline, color: Color(0xFF833ab4)),
              title: Text('How it works'),
              subtitle: Text('Learn about direct URL interception'),
              onTap: () {
                Navigator.pop(context);
                _showHowItWorksDialog();
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showHowItWorksDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('How Direct URL Interception Works'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '🎯 Direct Method (No Share Button)',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                '• Intercepts network requests automatically\n'
                '• Captures video URLs as they load\n'
                '• No need to click share buttons\n'
                '• Works with Reels, Posts, and Stories\n'
                '• Multiple quality options available',
              ),
              SizedBox(height: 16),
              Text(
                '⚡ Advantages:',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              SizedBox(height: 8),
              Text(
                '• Much faster than automation\n'
                '• More reliable\n'
                '• Works with private content\n'
                '• Better quality options\n'
                '• No popup interactions needed',
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Got it!'),
          ),
        ],
      ),
    );
  }
}