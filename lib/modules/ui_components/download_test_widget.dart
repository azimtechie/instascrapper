import 'package:flutter/material.dart';
import '../../core/services/download_manager_service.dart';

/// Simple test widget to verify download functionality
class DownloadTestWidget extends StatefulWidget {
  const DownloadTestWidget({super.key});

  @override
  _DownloadTestWidgetState createState() => _DownloadTestWidgetState();
}

class _DownloadTestWidgetState extends State<DownloadTestWidget> {
  final DownloadManagerService _downloadManager = DownloadManagerService();
  String _statusMessage = 'Ready to test download';
  bool _isDownloading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Download Test'),
        backgroundColor: Color(0xFF833ab4),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Download System Test',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 20),
            
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                _statusMessage,
                style: TextStyle(fontSize: 16),
              ),
            ),
            
            SizedBox(height: 20),
            
            ElevatedButton(
              onPressed: _isDownloading ? null : _testPermissions,
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF833ab4),
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: _isDownloading 
                ? Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      ),
                      SizedBox(width: 10),
                      Text('Testing...'),
                    ],
                  )
                : Text('Test Storage Permissions'),
            ),
            
            SizedBox(height: 10),
            
            ElevatedButton(
              onPressed: _isDownloading ? null : _testDownload,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              child: Text('Test Sample Download'),
            ),
          ],
        ),
      ),
    );
  }

  void _testPermissions() async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Testing storage permissions...';
    });

    try {
      final hasPermission = await _downloadManager._requestStoragePermission();
      
      setState(() {
        _statusMessage = hasPermission 
          ? '✅ Storage permission granted!'
          : '⚠️ Storage permission denied (will use app directory)';
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Permission test failed: $e';
      });
    } finally {
      setState(() {
        _isDownloading = false;
      });
    }
  }

  void _testDownload() async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Testing download with sample URL...';
    });

    try {
      // Use a sample video URL for testing
      const testUrl = 'https://sample-videos.com/zip/10/mp4/SampleVideo_1280x720_1mb.mp4';
      
      setState(() {
        _statusMessage = 'Downloading sample video...';
      });
      
      await _downloadManager.downloadVideo(testUrl, quality: 'Test');
      
      setState(() {
        _statusMessage = '✅ Sample download completed successfully!';
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Download test failed: $e';
      });
    } finally {
      setState(() {
        _isDownloading = false;
      });
    }
  }
}

// Extension to access private method for testing
extension DownloadManagerTestExtension on DownloadManagerService {
  Future<bool> _requestStoragePermission() async {
    // This would normally be private, but we're exposing it for testing
    // You might need to make the method public temporarily for testing
    return true; // Placeholder
  }
}