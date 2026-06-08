import 'video_crop_rect.dart';

class VideoExportConfig {
  final Duration start;
  final Duration end;
  final double volume;
  final bool muted;
  final int? targetWidth;
  final int? targetHeight;
  final double quality;
  final VideoCropRect? crop;

  const VideoExportConfig({
    required this.start,
    required this.end,
    this.volume = 1.0,
    this.muted = false,
    this.targetWidth,
    this.targetHeight,
    this.quality = 1.0,
    this.crop,
  });

  Duration get duration => end - start;

  bool get isValid {
    return start >= Duration.zero &&
        end > start &&
        volume.isFinite &&
        quality.isFinite &&
        _hasValidTargetSize &&
        (crop == null || crop!.isValid);
  }

  Map<String, Object?> toJson() {
    final currentCrop = crop;
    final hasValidTargetSize = _hasValidTargetSize;
    return <String, Object?>{
      'startMs': start.inMilliseconds,
      'endMs': end.inMilliseconds,
      'volume': _unitIntervalOrFallback(volume, 1.0),
      'muted': muted,
      'targetWidth': hasValidTargetSize ? _positiveOrNull(targetWidth) : null,
      'targetHeight': hasValidTargetSize ? _positiveOrNull(targetHeight) : null,
      'quality': _unitIntervalOrFallback(quality, 1.0),
      'crop': currentCrop != null && currentCrop.isValid
          ? currentCrop.toJson()
          : null,
    };
  }

  factory VideoExportConfig.fromJson(Map<dynamic, dynamic> json) {
    return VideoExportConfig(
      start: Duration(milliseconds: _readInt(json['startMs'])),
      end: Duration(milliseconds: _readInt(json['endMs'])),
      volume: _readDouble(json['volume'], 1.0),
      muted: json['muted'] == true,
      targetWidth: _readNullableInt(json['targetWidth']),
      targetHeight: _readNullableInt(json['targetHeight']),
      quality: _readDouble(json['quality'], 1.0),
      crop: _readCrop(json['crop']),
    );
  }

  VideoExportConfig copyWith({
    Duration? start,
    Duration? end,
    double? volume,
    bool? muted,
    int? targetWidth,
    int? targetHeight,
    double? quality,
    VideoCropRect? crop,
    bool clearTargetSize = false,
    bool clearCrop = false,
  }) {
    return VideoExportConfig(
      start: start ?? this.start,
      end: end ?? this.end,
      volume: volume ?? this.volume,
      muted: muted ?? this.muted,
      targetWidth: clearTargetSize ? null : targetWidth ?? this.targetWidth,
      targetHeight: clearTargetSize ? null : targetHeight ?? this.targetHeight,
      quality: quality ?? this.quality,
      crop: clearCrop ? null : crop ?? this.crop,
    );
  }

  bool get _hasValidTargetSize {
    if (targetWidth == null && targetHeight == null) return true;
    return _isPositive(targetWidth) && _isPositive(targetHeight);
  }

  static int _readInt(Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite) return value.round();
    return 0;
  }

  static int? _readNullableInt(Object? value) {
    if (value == null) return null;
    return _readInt(value);
  }

  static double _readDouble(Object? value, double fallback) {
    if (value is double && value.isFinite) return value;
    if (value is int) return value.toDouble();
    return fallback;
  }

  static VideoCropRect? _readCrop(Object? value) {
    if (value is Map<dynamic, dynamic>) {
      final crop = VideoCropRect.fromJson(value);
      return crop.isValid ? crop : null;
    }
    return null;
  }

  static bool _isPositive(int? value) {
    return value != null && value > 0;
  }

  static int? _positiveOrNull(int? value) {
    return _isPositive(value) ? value : null;
  }

  static double _unitIntervalOrFallback(double value, double fallback) {
    if (!value.isFinite) return fallback;
    if (value < 0.0) return 0.0;
    if (value > 1.0) return 1.0;
    return value;
  }
}
