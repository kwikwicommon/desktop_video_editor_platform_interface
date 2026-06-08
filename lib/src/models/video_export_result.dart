class VideoExportResult {
  final String outputPath;
  final Duration duration;
  final int fileSizeBytes;

  const VideoExportResult({
    required this.outputPath,
    required this.duration,
    required this.fileSizeBytes,
  });

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'outputPath': outputPath,
      'durationMs': duration.inMilliseconds,
      'fileSizeBytes': fileSizeBytes,
    };
  }

  factory VideoExportResult.fromJson(Map<dynamic, dynamic> json) {
    return VideoExportResult(
      outputPath: _readString(json['outputPath']),
      duration: Duration(milliseconds: _readInt(json['durationMs'])),
      fileSizeBytes: _readInt(json['fileSizeBytes']),
    );
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite) return value.round();
    return 0;
  }

  static String _readString(Object? value) {
    return value is String ? value : '';
  }
}
