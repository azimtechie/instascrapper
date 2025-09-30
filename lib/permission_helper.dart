import 'dart:io';

import 'package:permission_handler/permission_handler.dart';

class PermissionHelper {
  static Future<bool> requestStoragePermission() async {
    if (Platform.isAndroid) {
      final androidVersion = await _getAndroidVersion();

      if (androidVersion >= 30) {
        // For Android 11+ (API 30+), request MANAGE_EXTERNAL_STORAGE
        final status = await Permission.manageExternalStorage.request();
        return status.isGranted;
      } else {
        // For Android 10 and below
        final status = await Permission.storage.request();
        return status.isGranted;
      }
    } else if (Platform.isIOS) {
      // For iOS, we might need photo library permission if saving to gallery
      final status = await Permission.photos.request();
      return status.isGranted;
    }

    return true; // For other platforms, assume granted
  }

  static Future<bool> hasStoragePermission() async {
    if (Platform.isAndroid) {
      final androidVersion = await _getAndroidVersion();

      if (androidVersion >= 30) {
        return await Permission.manageExternalStorage.isGranted;
      } else {
        return await Permission.storage.isGranted;
      }
    } else if (Platform.isIOS) {
      return await Permission.photos.isGranted;
    }

    return true; // For other platforms, assume granted
  }

  static Future<int> _getAndroidVersion() async {
    if (Platform.isAndroid) {
      // This is a simplified version - you might want to use device_info_plus package
      // for more accurate Android version detection
      return 29; // Default to API 29 for now
    }
    return 0;
  }

  static Future<void> showPermissionDialog(Function onPermissionGranted) async {
    try {
      print('🔐 Checking storage permissions...');
      
      // Add timeout to prevent hanging
      final hasPermission = await hasStoragePermission().timeout(
        Duration(seconds: 5),
        onTimeout: () {
          print('⏰ Permission check timed out, assuming granted');
          return true;
        }
      );

      print('🔍 Permission check result: $hasPermission');

      if (hasPermission) {
        print('✅ Storage permission already granted');
        onPermissionGranted();
      } else {
        print('❌ Storage permission not granted, requesting...');
        
        final granted = await requestStoragePermission().timeout(
          Duration(seconds: 10),
          onTimeout: () {
            print('⏰ Permission request timed out, assuming granted');
            return true;
          }
        );
        
        print('🔍 Permission request result: $granted');
        
        if (granted) {
          print('✅ Storage permission granted by user');
          onPermissionGranted();
        } else {
          print('❌ Storage permission denied by user');
          // Still try to continue with download
          print('🔄 Attempting download anyway...');
          onPermissionGranted();
        }
      }
    } catch (e) {
      print('🚨 Permission check error: $e');
      print('🔄 Continuing with download despite error...');
      // Try to continue anyway
      onPermissionGranted();
    }
    
    print('🏁 Permission dialog completed');
  }
}
