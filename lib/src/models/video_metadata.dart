class VideoMetadata {
  final int width;
  final int height;
  final Duration duration;
  final String codec;
  final double frameRate;

  const VideoMetadata({
    required this.width,
    required this.height,
    required this.duration,
    this.codec = '',
    this.frameRate = 0,
  });

  bool get isValid => width > 0 && height > 0 && duration > Duration.zero;

  double get aspectRatio {
    if (width <= 0 || height <= 0) return 0;
    return width / height;
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'width': width,
      'height': height,
      'durationMs': duration.inMilliseconds,
      'codec': codec,
      'frameRate': frameRate,
    };
  }

  factory VideoMetadata.fromJson(Map<dynamic, dynamic> json) {
    return VideoMetadata(
      width: _readInt(json['width']),
      height: _readInt(json['height']),
      duration: Duration(milliseconds: _readInt(json['durationMs'])),
      codec: _readString(json['codec']),
      frameRate: _readDouble(json['frameRate']),
    );
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite) return value.round();
    return 0;
  }

  static double _readDouble(Object? value) {
    if (value is double && value.isFinite) return value;
    if (value is int) return value.toDouble();
    return 0;
  }

  static String _readString(Object? value) {
    return value is String ? value : '';
  }
}
