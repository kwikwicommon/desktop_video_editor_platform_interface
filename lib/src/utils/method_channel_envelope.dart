import 'dart:typed_data';

import '../messages/video_editor_messages.dart';
import '../models/video_failure.dart';

AppFailure failureFromEnvelope(
  Map<dynamic, dynamic> envelope, {
  VideoEditorMessages messages = const VideoEditorMessages(),
  String? fallbackMessage,
}) {
  final failure = _readMap(envelope['failure']);
  final status =
      _readString(envelope['status']) ??
      _readString(failure['status']) ??
      _readString(failure['code']) ??
      'nativeFailure';
  final nativeCode =
      _readString(failure['nativeCode']) ?? _readString(failure['code']) ?? '';
  final domain = _readString(failure['domain']) ?? '';
  final details = failure['details'];
  return AppFailure(
    code: failureCodeForStatus(status),
    message:
        _readString(failure['message']) ??
        fallbackMessage ??
        messages.exportFailed,
    recoverySuggestion:
        _readString(failure['recoverySuggestion']) ??
        messages.continueWithoutVideoEditing,
    nativeCode: nativeCode,
    domain: domain,
    cause:
        details ??
        (nativeCode.isNotEmpty
            ? nativeCode
            : (domain.isNotEmpty ? domain : null)),
  );
}

AppFailureCode failureCodeForStatus(String status) {
  switch (status) {
    case 'cancelled':
      return AppFailureCode.cancelled;
    case 'invalidInput':
      return AppFailureCode.invalidInput;
    case 'notFound':
      return AppFailureCode.notFound;
    case 'permissionDenied':
      return AppFailureCode.permissionDenied;
    case 'requiresRestart':
      return AppFailureCode.requiresRestart;
    case 'unsupportedPlatform':
      return AppFailureCode.unsupportedPlatform;
    case 'unsupported':
      return AppFailureCode.unsupported;
    case 'notConfigured':
      return AppFailureCode.notConfigured;
    case 'unavailable':
      return AppFailureCode.unavailable;
    case 'fileSystem':
      return AppFailureCode.fileSystem;
    case 'ioFailure':
      return AppFailureCode.ioFailure;
    case 'platform':
      return AppFailureCode.platform;
    case 'serialization':
      return AppFailureCode.serialization;
    case 'unknown':
      return AppFailureCode.unknown;
    default:
      return AppFailureCode.nativeFailure;
  }
}

Uint8List? readEnvelopeBytes(Object? value) {
  if (value is Uint8List) return value;
  if (value is ByteData) {
    return value.buffer.asUint8List(value.offsetInBytes, value.lengthInBytes);
  }
  if (value is ByteBuffer) return value.asUint8List();
  if (value is List) return _bytesFromList(value);
  return null;
}

Uint8List? _bytesFromList(List<dynamic> value) {
  final bytes = Uint8List(value.length);
  for (var index = 0; index < value.length; index += 1) {
    final byte = value[index];
    if (byte is! int || byte < 0 || byte > 255) {
      return null;
    }
    bytes[index] = byte;
  }
  return bytes;
}

Map<dynamic, dynamic> _readMap(Object? value) {
  if (value is Map<dynamic, dynamic>) return value;
  return const <dynamic, dynamic>{};
}

String? _readString(Object? value) {
  if (value is String && value.isNotEmpty) return value;
  return null;
}
