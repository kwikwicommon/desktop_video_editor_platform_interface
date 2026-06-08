class VideoCropRect {
  final double x;
  final double y;
  final double width;
  final double height;

  const VideoCropRect({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
  });

  bool get isValid {
    return x.isFinite &&
        y.isFinite &&
        width.isFinite &&
        height.isFinite &&
        x >= 0 &&
        y >= 0 &&
        width > 0 &&
        height > 0;
  }

  Map<String, Object?> toJson() {
    return <String, Object?>{
      'x': _finiteOrZero(x),
      'y': _finiteOrZero(y),
      'width': _finiteOrZero(width),
      'height': _finiteOrZero(height),
    };
  }

  factory VideoCropRect.fromJson(Map<dynamic, dynamic> json) {
    return VideoCropRect(
      x: _readDouble(json['x']),
      y: _readDouble(json['y']),
      width: _readDouble(json['width']),
      height: _readDouble(json['height']),
    );
  }

  static double _readDouble(Object? value) {
    if (value is double && value.isFinite) return value;
    if (value is int) return value.toDouble();
    return 0.0;
  }

  static double _finiteOrZero(double value) {
    return value.isFinite ? value : 0.0;
  }
}
