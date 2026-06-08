import 'dart:typed_data';

import '../models/app_result.dart';
import '../models/video_crop_rect.dart';
import '../models/video_export_progress.dart';

abstract class VideoEditorPlatform {
  Future<AppResult<void>> play(int viewId);

  Future<AppResult<void>> pause(int viewId);

  Future<AppResult<void>> seek(int viewId, Duration position);

  Future<AppResult<Duration>> getPosition(int viewId);

  Future<AppResult<void>> setVolume(int viewId, double volume, bool muted);

  Future<AppResult<Uint8List>> getPreviewFrame(
    String inputPath,
    Duration position,
  );

  Future<AppResult<List<Uint8List>>> getPreviewFrames(
    String inputPath,
    List<Duration> positions,
  );

  Future<AppResult<String>> exportVideo({
    required String inputPath,
    required Duration start,
    required Duration end,
    required double volume,
    required bool muted,
    int? targetWidth,
    int? targetHeight,
    double quality,
    VideoCropRect? crop,
    String? operationId,
    VideoExportProgressCallback? onProgress,
  });

  Future<AppResult<void>> cancelExport(String operationId);
}
