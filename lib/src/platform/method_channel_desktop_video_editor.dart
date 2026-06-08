
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../messages/video_editor_messages.dart';
import '../models/app_result.dart';
import '../models/video_crop_rect.dart';
import '../models/video_export_progress.dart';
import '../utils/method_channel_envelope.dart';
import 'desktop_video_editor_platform.dart';

class MethodChannelVideoEditorPlatform implements VideoEditorPlatform {
  static const MethodChannel defaultChannel = MethodChannel(
    'desktop_video_editor/native',
  );

  final MethodChannel channel;
  final VideoEditorMessages messages;

  AppFailure? _lastFailure;
  static final Map<String, VideoExportProgressCallback> _progressCallbacks =
      <String, VideoExportProgressCallback>{};
  static final Set<String> _activeOperationIds = <String>{};
  static int _operationCounter = 0;

  MethodChannelVideoEditorPlatform({
    MethodChannel? channel,
    this.messages = const VideoEditorMessages(),
  }) : channel = channel ?? defaultChannel {
    this.channel.setMethodCallHandler(_handleNativeMethodCall);
  }

  AppFailure? get lastFailure => _lastFailure;

  @override
  Future<AppResult<void>> play(int viewId) {
    return _invokeVoid('play', {'viewId': viewId});
  }

  @override
  Future<AppResult<void>> pause(int viewId) {
    return _invokeVoid('pause', {'viewId': viewId});
  }

  @override
  Future<AppResult<void>> seek(int viewId, Duration position) {
    if (position < Duration.zero) {
      return Future<AppResult<void>>.value(
        _setFailure<void>(AppFailureCode.invalidInput, messages.invalidInput),
      );
    }
    return _invokeVoid('seek', {
      'viewId': viewId,
      'positionMs': position.inMilliseconds,
    });
  }

  @override
  Future<AppResult<void>> setVolume(int viewId, double volume, bool muted) {
    if (!volume.isFinite) {
      return Future<AppResult<void>>.value(
        _setFailure<void>(AppFailureCode.invalidInput, messages.invalidInput),
      );
    }
    return _invokeVoid('setVolume', {
      'viewId': viewId,
      'volume': _clampUnitInterval(volume),
      'muted': muted,
    });
  }

  @override
  Future<AppResult<Duration>> getPosition(int viewId) async {
    if (!_isSupportedHost) {
      return _setFailure(
        AppFailureCode.unsupportedPlatform,
        messages.unsupportedPlatform,
      );
    }
    final invalidView = _validateViewId<Duration>(viewId);
    if (invalidView != null) return invalidView;
    try {
      final raw = await channel.invokeMethod<Object?>('getPosition', {
        'viewId': viewId,
      });
      if (raw is Map<dynamic, dynamic>) {
        if (raw['status'] != 'success') {
          return AppResult.failure(
            _setEnvelopeFailure(raw, fallbackMessage: messages.commandFailed),
          );
        }
        final payload = raw['payload'];
        final positionMs = payload is Map<dynamic, dynamic>
            ? _readIntOrNull(payload['positionMs'])
            : _readIntOrNull(payload);
        if (positionMs == null) {
          return _setFailure(
            AppFailureCode.serialization,
            messages.protocolMismatch,
            cause: raw,
          );
        }
        _lastFailure = null;
        return AppResult.success(Duration(milliseconds: positionMs));
      }
      final positionMs = _readIntOrNull(raw);
      if (positionMs == null) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      _lastFailure = null;
      return AppResult.success(Duration(milliseconds: positionMs));
    } on MissingPluginException catch (error, stackTrace) {
      return _setMissingPluginFailure(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      return _setPlatformFailure(
        error,
        stackTrace,
        fallbackMessage: messages.commandFailed,
      );
    }
  }

  @override
  Future<AppResult<Uint8List>> getPreviewFrame(
    String inputPath,
    Duration position,
  ) async {
    if (!_isSupportedHost) {
      return _setFailure(
        AppFailureCode.unsupportedPlatform,
        messages.unsupportedPlatform,
      );
    }
    final invalidInput = _validatePreviewInput<Uint8List>(inputPath, <Duration>[
      position,
    ]);
    if (invalidInput != null) return invalidInput;
    try {
      final raw = await channel.invokeMethod<Object?>('getPreviewFrame', {
        'inputPath': inputPath,
        'positionMs': position.inMilliseconds,
      });
      if (raw is! Map<dynamic, dynamic>) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      if (raw['status'] != 'success') {
        return AppResult.failure(
          _setEnvelopeFailure(
            raw,
            fallbackMessage: messages.previewFrameFailed,
          ),
        );
      }
      final payload = raw['payload'];
      if (payload is! Map<dynamic, dynamic>) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      final bytes = readEnvelopeBytes(payload['imageBytes']);
      if (bytes == null || bytes.isEmpty) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      _lastFailure = null;
      return AppResult.success(bytes);
    } on MissingPluginException catch (error, stackTrace) {
      return _setMissingPluginFailure(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      return _setPlatformFailure(
        error,
        stackTrace,
        fallbackMessage: messages.previewFrameFailed,
      );
    }
  }

  @override
  Future<AppResult<List<Uint8List>>> getPreviewFrames(
    String inputPath,
    List<Duration> positions,
  ) async {
    if (!_isSupportedHost) {
      return _setFailure(
        AppFailureCode.unsupportedPlatform,
        messages.unsupportedPlatform,
      );
    }
    if (positions.isEmpty) {
      _lastFailure = null;
      return const AppResult.success(<Uint8List>[]);
    }
    final invalidInput = _validatePreviewInput<List<Uint8List>>(
      inputPath,
      positions,
    );
    if (invalidInput != null) return invalidInput;
    try {
      final raw = await channel.invokeMethod<Object?>('getPreviewFrames', {
        'inputPath': inputPath,
        'positionsMs': positions
            .map((position) => position.inMilliseconds)
            .toList(growable: false),
      });
      if (raw is! Map<dynamic, dynamic>) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      if (raw['status'] != 'success') {
        return AppResult.failure(
          _setEnvelopeFailure(
            raw,
            fallbackMessage: messages.previewFrameFailed,
          ),
        );
      }
      final payload = raw['payload'];
      if (payload is! Map<dynamic, dynamic>) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      final rawFrames = payload['frames'];
      if (rawFrames is! List<dynamic>) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      if (rawFrames.length != positions.length) {
        return _setFailure(
          AppFailureCode.serialization,
          messages.protocolMismatch,
          cause: raw,
        );
      }
      final frames = <Uint8List>[];
      for (final rawFrame in rawFrames) {
        final bytes = readEnvelopeBytes(rawFrame);
        if (bytes == null || bytes.isEmpty) {
          return _setFailure(
            AppFailureCode.serialization,
            messages.protocolMismatch,
            cause: raw,
          );
        }
        frames.add(bytes);
      }
      _lastFailure = null;
      return AppResult.success(frames);
    } on MissingPluginException catch (error, stackTrace) {
      return _setMissingPluginFailure(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      return _setPlatformFailure(
        error,
        stackTrace,
        fallbackMessage: messages.previewFrameFailed,
      );
    }
  }

  @override
  Future<AppResult<String>> exportVideo({
    required String inputPath,
    required Duration start,
    required Duration end,
    required double volume,
    required bool muted,
    int? targetWidth,
    int? targetHeight,
    double quality = 1.0,
    VideoCropRect? crop,
    String? operationId,
    VideoExportProgressCallback? onProgress,
  }) async {
    if (!_isSupportedHost) {
      return _setFailure(
        AppFailureCode.unsupportedPlatform,
        messages.unsupportedPlatform,
      );
    }
    final validationFailure = _validateExportRequest<String>(
      inputPath: inputPath,
      start: start,
      end: end,
      volume: volume,
      quality: quality,
      targetWidth: targetWidth,
      targetHeight: targetHeight,
      crop: crop,
      operationId: operationId,
    );
    if (validationFailure != null) return validationFailure;
    final resolvedOperationId = operationId ?? _nextOperationId();
    if (_activeOperationIds.contains(resolvedOperationId)) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Duplicate export operation id: $resolvedOperationId',
      );
    }
    _activeOperationIds.add(resolvedOperationId);
    if (onProgress != null) {
      _progressCallbacks[resolvedOperationId] = onProgress;
    }
    try {
      final raw = await channel.invokeMethod<Object?>('exportVideo', {
        'inputPath': inputPath,
        'startMs': start.inMilliseconds,
        'endMs': end.inMilliseconds,
        'volume': _clampUnitInterval(volume),
        'muted': muted,
        'targetWidth': targetWidth,
        'targetHeight': targetHeight,
        'quality': _clampUnitInterval(quality),
        'crop': crop?.toJson(),
        'operationId': resolvedOperationId,
      });
      final path = _pathFromExportResponse(raw);
      if (path == null || path.isEmpty) {
        final failure = _lastFailure;
        if (failure != null) {
          return AppResult.failure(failure);
        }
        return _setFailure(AppFailureCode.nativeFailure, messages.exportFailed);
      }
      _lastFailure = null;
      return AppResult.success(path);
    } on MissingPluginException catch (error, stackTrace) {
      return _setMissingPluginFailure(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      return _setPlatformFailure(
        error,
        stackTrace,
        fallbackMessage: messages.exportFailed,
      );
    } finally {
      _activeOperationIds.remove(resolvedOperationId);
      if (onProgress != null) {
        _progressCallbacks.remove(resolvedOperationId);
      }
    }
  }

  @override
  Future<AppResult<void>> cancelExport(String operationId) {
    if (operationId.trim().isEmpty) {
      return Future<AppResult<void>>.value(
        _setFailure<void>(AppFailureCode.invalidInput, messages.invalidInput),
      );
    }
    return _invokeVoid('cancelExport', {'operationId': operationId});
  }

  Future<void> _handleNativeMethodCall(MethodCall call) async {
    if (call.method != 'exportProgress') {
      return;
    }
    final arguments = call.arguments;
    if (arguments is! Map<dynamic, dynamic>) {
      return;
    }
    final progress = VideoExportProgress.fromJson(arguments);
    if (progress.operationId.isEmpty) {
      return;
    }
    final callback = _progressCallbacks[progress.operationId];
    callback?.call(progress);
  }

  Future<AppResult<void>> _invokeVoid(
    String method,
    Map<String, Object?> arguments,
  ) async {
    if (!_isSupportedHost) {
      return _setFailure(
        AppFailureCode.unsupportedPlatform,
        messages.unsupportedPlatform,
      );
    }
    final viewId = arguments['viewId'];
    if (viewId is int) {
      final invalidView = _validateViewId<void>(viewId);
      if (invalidView != null) return invalidView;
    }
    try {
      final raw = await channel.invokeMethod<Object?>(method, arguments);
      if (raw is Map<dynamic, dynamic>) {
        if (raw['status'] != 'success') {
          return AppResult.failure(
            _setEnvelopeFailure(raw, fallbackMessage: messages.commandFailed),
          );
        }
        _lastFailure = null;
        return const AppResult.success();
      }
      if (raw == true || raw == null) {
        _lastFailure = null;
        return const AppResult.success();
      }
      return _setFailure(AppFailureCode.nativeFailure, messages.commandFailed);
    } on MissingPluginException catch (error, stackTrace) {
      return _setMissingPluginFailure(error, stackTrace);
    } on PlatformException catch (error, stackTrace) {
      return _setPlatformFailure(
        error,
        stackTrace,
        fallbackMessage: messages.commandFailed,
      );
    }
  }

  AppFailure _setEnvelopeFailure(
    Map<dynamic, dynamic> envelope, {
    String? fallbackMessage,
  }) {
    final failure = failureFromEnvelope(
      envelope,
      messages: messages,
      fallbackMessage: fallbackMessage,
    );
    _lastFailure = failure;
    return failure;
  }

  AppResult<T> _setMissingPluginFailure<T>(
    MissingPluginException error,
    StackTrace stackTrace,
  ) {
    return _setFailure(
      AppFailureCode.unsupported,
      messages.nativeBridgeNotRegistered,
      cause: error,
      stackTrace: stackTrace,
    );
  }

  AppResult<T> _setPlatformFailure<T>(
    PlatformException error,
    StackTrace stackTrace, {
    required String fallbackMessage,
  }) {
    final message = error.message;
    return _setFailure(
      _platformFailureCode(error.code),
      message == null || message.isEmpty ? fallbackMessage : message,
      nativeCode: error.code,
      cause: error.details,
      stackTrace: stackTrace,
    );
  }

  AppResult<T> _setFailure<T>(
    AppFailureCode code,
    String message, {
    String? recoverySuggestion,
    String nativeCode = '',
    Object? cause,
    StackTrace? stackTrace,
  }) {
    return AppResult.failure(
      _recordFailure(
        code,
        message,
        recoverySuggestion: recoverySuggestion,
        nativeCode: nativeCode,
        cause: cause,
        stackTrace: stackTrace,
      ),
    );
  }

  AppFailure _recordFailure(
    AppFailureCode code,
    String message, {
    String? recoverySuggestion,
    String nativeCode = '',
    Object? cause,
    StackTrace? stackTrace,
  }) {
    final failure = AppFailure(
      code: code,
      message: message,
      recoverySuggestion:
          recoverySuggestion ?? messages.continueWithoutVideoEditing,
      nativeCode: nativeCode,
      cause: cause,
      stackTrace: stackTrace,
    );
    _lastFailure = failure;
    return failure;
  }

  String? _pathFromExportResponse(Object? raw) {
    if (raw is String && raw.isNotEmpty) return raw;
    if (raw is Map<dynamic, dynamic>) {
      if (raw['status'] != 'success') {
        _setEnvelopeFailure(raw, fallbackMessage: messages.exportFailed);
        return null;
      }
      final payload = raw['payload'];
      if (payload is String && payload.isNotEmpty) return payload;
      if (payload is Map<dynamic, dynamic>) {
        final outputPath = _readStringOrNull(payload['outputPath']);
        if (outputPath != null) return outputPath;
      }
      _recordFailure(
        AppFailureCode.serialization,
        messages.protocolMismatch,
        cause: raw,
      );
      return null;
    }
    _recordFailure(
      AppFailureCode.serialization,
      messages.protocolMismatch,
      cause: raw,
    );
    return null;
  }

  AppResult<T>? _validateViewId<T>(int viewId) {
    if (viewId >= 0) return null;
    return _setFailure(AppFailureCode.invalidInput, messages.invalidInput);
  }

  AppResult<T>? _validatePreviewInput<T>(
    String inputPath,
    List<Duration> positions,
  ) {
    if (inputPath.trim().isEmpty) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Input path is empty.',
      );
    }
    for (final position in positions) {
      if (position < Duration.zero) {
        return _setFailure(
          AppFailureCode.invalidInput,
          messages.invalidInput,
          cause: 'Preview position is negative.',
        );
      }
    }
    return null;
  }

  AppResult<T>? _validateExportRequest<T>({
    required String inputPath,
    required Duration start,
    required Duration end,
    required double volume,
    required double quality,
    required int? targetWidth,
    required int? targetHeight,
    required VideoCropRect? crop,
    required String? operationId,
  }) {
    if (inputPath.trim().isEmpty) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Input path is empty.',
      );
    }
    if (start < Duration.zero || end <= start) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Export trim range is invalid.',
      );
    }
    if (!volume.isFinite || !quality.isFinite) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Volume or quality is not finite.',
      );
    }
    if (!_hasValidTargetSize(targetWidth, targetHeight)) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Target width and height must both be positive when set.',
      );
    }
    if (crop != null && !crop.isValid) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Crop rectangle is invalid.',
      );
    }
    if (operationId != null && operationId.trim().isEmpty) {
      return _setFailure(
        AppFailureCode.invalidInput,
        messages.invalidInput,
        cause: 'Export operation id is empty.',
      );
    }
    return null;
  }

  bool _hasValidTargetSize(int? targetWidth, int? targetHeight) {
    if (targetWidth == null && targetHeight == null) return true;
    return targetWidth != null &&
        targetHeight != null &&
        targetWidth > 0 &&
        targetHeight > 0;
  }

  int? _readIntOrNull(Object? value) {
    if (value is int) return value;
    if (value is double && value.isFinite) return value.round();
    return null;
  }

  String? _readStringOrNull(Object? value) {
    if (value is String && value.isNotEmpty) return value;
    return null;
  }

  double _clampUnitInterval(double value) {
    if (value <= 0.0) return 0.0;
    if (value >= 1.0) return 1.0;
    return value;
  }

  AppFailureCode _platformFailureCode(String code) {
    final mapped = failureCodeForStatus(code);
    if (mapped == AppFailureCode.nativeFailure && code != 'nativeFailure') {
      return AppFailureCode.platform;
    }
    return mapped;
  }

  bool get _isSupportedHost {
    return defaultTargetPlatform == TargetPlatform.macOS ||
        defaultTargetPlatform == TargetPlatform.windows;
  }

  String _nextOperationId() {
    _operationCounter += 1;
    return 'export_${DateTime.now().microsecondsSinceEpoch}_$_operationCounter';
  }
}
