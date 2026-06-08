class VideoEditorMessages {
  final String unsupportedPlatform;
  final String windowsPreviewOnly;
  final String commandFailed;
  final String previewFrameFailed;
  final String exportFailed;
  final String invalidInput;
  final String protocolMismatch;
  final String nativeBridgeNotRegistered;
  final String playerNotReady;
  final String continueWithoutVideoEditing;

  const VideoEditorMessages({
    this.unsupportedPlatform =
        'Video editing is available on macOS and Windows only.',
    this.windowsPreviewOnly =
        'Video preview frame extraction is available on Windows only.',
    this.commandFailed = 'The video editing command failed.',
    this.previewFrameFailed = 'The video preview frame could not be loaded.',
    this.exportFailed = 'Video export failed.',
    this.invalidInput = 'The video editing request is invalid.',
    this.protocolMismatch = 'The video editor returned an unexpected response.',
    this.nativeBridgeNotRegistered =
        'The desktop_video_editor native plugin is not registered.',
    this.playerNotReady = 'The video player is not ready.',
    this.continueWithoutVideoEditing =
        'Continue without video editing or try again later.',
  });
}
