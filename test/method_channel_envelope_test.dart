
import 'package:desktop_video_editor_platform_interface/desktop_video_editor_platform_interface.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('desktop_video_editor_platform_interface/test');

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    channel.setMethodCallHandler(null);
  });

  test('failureFromEnvelope maps status and native fields', () {
    final failure = failureFromEnvelope({
      'status': 'ioFailure',
      'failure': {
        'message': 'Export could not be written.',
        'recoverySuggestion': 'Check disk access.',
        'nativeCode': '0x80070005',
        'domain': 'desktop_video_editor_windows',
      },
    });

    expect(failure.code, AppFailureCode.ioFailure);
    expect(failure.message, 'Export could not be written.');
    expect(failure.recoverySuggestion, 'Check disk access.');
    expect(failure.nativeCode, '0x80070005');
    expect(failure.domain, 'desktop_video_editor_windows');
  });

  test('failureFromEnvelope uses injectable fallback messages', () {
    const messages = VideoEditorMessages(
      exportFailed: 'Fallback export failure.',
      continueWithoutVideoEditing: 'Fallback recovery.',
    );

    final failure = failureFromEnvelope({
      'status': 'unexpected',
    }, messages: messages);

    expect(failure.code, AppFailureCode.nativeFailure);
    expect(failure.message, 'Fallback export failure.');
    expect(failure.recoverySuggestion, 'Fallback recovery.');
  });

  test('failureFromEnvelope uses method fallback message', () {
    final failure = failureFromEnvelope({
      'status': 'invalidInput',
    }, fallbackMessage: 'Preview failed.');

    expect(failure.code, AppFailureCode.invalidInput);
    expect(failure.message, 'Preview failed.');
  });

  test('readEnvelopeBytes accepts typed and dynamic byte lists', () {
    expect(readEnvelopeBytes(Uint8List.fromList(<int>[1, 2])), <int>[1, 2]);
    expect(readEnvelopeBytes(<dynamic>[3, 4]), <int>[3, 4]);
    expect(readEnvelopeBytes(<int>[255, 0]), <int>[255, 0]);
    expect(readEnvelopeBytes(<int>[-1]), isNull);
    expect(readEnvelopeBytes(<dynamic>[256]), isNull);
  });

  test('VideoExportConfig serializes export arguments', () {
    const config = VideoExportConfig(
      start: Duration(seconds: 1),
      end: Duration(seconds: 4),
      volume: 0.5,
      muted: true,
      targetWidth: 640,
      targetHeight: 360,
      quality: 0.75,
      crop: VideoCropRect(x: 10, y: 20, width: 320, height: 180),
    );

    expect(config.toJson(), <String, Object?>{
      'startMs': 1000,
      'endMs': 4000,
      'volume': 0.5,
      'muted': true,
      'targetWidth': 640,
      'targetHeight': 360,
      'quality': 0.75,
      'crop': <String, Object?>{
        'x': 10.0,
        'y': 20.0,
        'width': 320.0,
        'height': 180.0,
      },
    });

    final parsed = VideoExportConfig.fromJson(config.toJson());
    expect(parsed.start, config.start);
    expect(parsed.end, config.end);
    expect(parsed.volume, config.volume);
    expect(parsed.muted, isTrue);
    expect(parsed.targetWidth, config.targetWidth);
    expect(parsed.targetHeight, config.targetHeight);
    expect(parsed.quality, config.quality);
    expect(parsed.crop!.x, 10.0);
    expect(parsed.crop!.y, 20.0);
    expect(parsed.crop!.width, 320.0);
    expect(parsed.crop!.height, 180.0);
  });

  test('VideoExportConfig normalizes unsafe numeric fields', () {
    const config = VideoExportConfig(
      start: Duration.zero,
      end: Duration(seconds: 1),
      volume: 2,
      quality: -1,
      targetWidth: 0,
      targetHeight: 720,
      crop: VideoCropRect(x: double.nan, y: 0, width: 100, height: 100),
    );

    expect(config.isValid, isFalse);
    expect(config.toJson()['volume'], 1.0);
    expect(config.toJson()['quality'], 0.0);
    expect(config.toJson()['targetWidth'], isNull);
    expect(config.toJson()['targetHeight'], isNull);
    expect(config.toJson()['crop'], isNull);
  });

  test('VideoCropRect rejects negative origins', () {
    const crop = VideoCropRect(x: -1, y: 0, width: 100, height: 100);

    expect(crop.isValid, isFalse);
  });

  test('VideoExportConfig copyWith can clear optional fields', () {
    const config = VideoExportConfig(
      start: Duration.zero,
      end: Duration(seconds: 1),
      targetWidth: 640,
      targetHeight: 360,
      crop: VideoCropRect(x: 0, y: 0, width: 100, height: 100),
    );

    final updated = config.copyWith(clearTargetSize: true, clearCrop: true);

    expect(updated.targetWidth, isNull);
    expect(updated.targetHeight, isNull);
    expect(updated.crop, isNull);
  });

  test('method channel maps missing plugin to AppResult failure', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final platform = MethodChannelVideoEditorPlatform(channel: channel);

    final result = await platform.play(1);

    expect(result.isFailure, isTrue);
    expect(result.requireFailure.code, AppFailureCode.unsupported);
  });

  test('method channel rejects mismatched preview frame counts', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
    final platform = MethodChannelVideoEditorPlatform(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          expect(call.method, 'getPreviewFrames');
          return <String, Object?>{
            'status': 'success',
            'payload': <String, Object?>{
              'frames': <Uint8List>[
                Uint8List.fromList(<int>[1]),
              ],
            },
          };
        });

    final result = await platform.getPreviewFrames('/tmp/input.mp4', <Duration>[
      Duration.zero,
      const Duration(milliseconds: 16),
    ]);

    expect(result.isFailure, isTrue);
    expect(result.requireFailure.code, AppFailureCode.serialization);
  });
}
