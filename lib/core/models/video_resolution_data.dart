class VideoResolutionData {
  final String quality;
  final String url;
  final int height;
  final int width;
  final double fileSize; // in MB

  VideoResolutionData({
    required this.quality,
    required this.url,
    required this.height,
    required this.width,
    this.fileSize = 0.0,
  });

  String get displayName {
    return '$quality (${height}p)';
  }

  String get formattedFileSize {
    if (fileSize > 0) {
      return '${fileSize.toStringAsFixed(1)} MB';
    }
    return 'Unknown size';
  }

  @override
  String toString() {
    return 'VideoResolutionData(quality: $quality, height: $height, url: ${url.substring(0, 50)}...)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is VideoResolutionData &&
        other.quality == quality &&
        other.height == height &&
        other.url == url;
  }

  @override
  int get hashCode {
    return quality.hashCode ^ height.hashCode ^ url.hashCode;
  }
}