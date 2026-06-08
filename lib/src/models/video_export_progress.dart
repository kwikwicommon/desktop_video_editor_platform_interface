class VideoExportProgress {
  final String operationId;
  final double progress;

  const VideoExportProgress({
    required this.operationId,
    required this.progress,
  });

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'operationId': operationId,
      'progress': _normalizeProgress(progress),
    };
  }

  factory VideoExportProgress.fromJson(Map<dynamic, dynamic> json) {
    return VideoExportProgress(
      operationId: _readString(json['operationId']),
      progress: _normalizeProgress(_readDouble(json['progress'])),
    );
  }

  static double _readDouble(Object? value) {
    if (value is double && value.isFinite) return value;
    if (value is int) return value.toDouble();
    return 0.0;
  }

  static String _readString(Object? value) {
    return value is String ? value : '';
  }

  static double _normalizeProgress(double value) {
    if (!value.isFinite || value <= 0.0) return 0.0;
    if (value >= 1.0) return 1.0;
    return value;
  }
}

typedef VideoExportProgressCallback = void Function(
  VideoExportProgress progress,
);
