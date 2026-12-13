import 'dart:io';
import 'dart:ui';

import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../error/failures.dart';
import '../error/result.dart';
import '../utils/logger.dart';

/// Saves, opens and shares files on the phone, the same way on Android
/// and iOS. Never throws.
abstract interface class FileService {
  /// Writes [bytes] to the app's documents folder as [fileName] and
  /// returns the path. On iOS the folder shows in the Files app.
  Future<Result<String>> saveDocument(String fileName, List<int> bytes);

  /// Writes [bytes] to the temporary folder, for a copy opened once.
  Future<Result<String>> saveTemporary(String fileName, List<int> bytes);

  /// Opens [path] in another app that handles [mimeType].
  Future<Result<void>> open(String path, {required String mimeType});

  /// Opens the share sheet for [path]. On iPad the sheet points at
  /// [origin], the global rectangle of the button that was tapped.
  Future<Result<void>> share(
    String path, {
    required String mimeType,
    Rect? origin,
  });
}

/// MIME type of an .xlsx file.
const xlsxMimeType =
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';

/// [FileService] over path_provider, open_filex and share_plus.
class DeviceFileService implements FileService {
  /// Creates the service.
  const DeviceFileService();

  /// iOS Uniform Type Identifiers for the MIME types the app opens.
  static const _utis = {xlsxMimeType: 'org.openxmlformats.spreadsheetml.sheet'};

  @override
  Future<Result<String>> saveDocument(String fileName, List<int> bytes) =>
      _write(getApplicationDocumentsDirectory, fileName, bytes);

  @override
  Future<Result<String>> saveTemporary(String fileName, List<int> bytes) =>
      _write(getTemporaryDirectory, fileName, bytes);

  Future<Result<String>> _write(
    Future<Directory> Function() folder,
    String fileName,
    List<int> bytes,
  ) async {
    try {
      final dir = await folder();
      final file = File(
        '${dir.path}${Platform.pathSeparator}${safeFileName(fileName)}',
      );
      await file.writeAsBytes(bytes, flush: true);
      return Ok(file.path);
    } catch (e, s) {
      AppLogger.error('Saving $fileName failed', error: e, stackTrace: s);
      return const Err(ExportFailure());
    }
  }

  /// [name] without any folder part or unusual characters, so a name
  /// from Firestore can never write outside the folder.
  static String safeFileName(String name) {
    final base = name.split(RegExp(r'[/\\]')).last;
    final cleaned = base.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    return cleaned.isEmpty || cleaned.startsWith('.')
        ? 'export$cleaned'
        : cleaned;
  }

  @override
  Future<Result<void>> open(String path, {required String mimeType}) async {
    try {
      final result = await OpenFilex.open(
        path,
        type: mimeType,
        uti: _utis[mimeType],
      );
      return switch (result.type) {
        ResultType.done => const Ok(null),
        ResultType.noAppToOpen => const Err(NoAppToOpenFailure()),
        _ => _openFailed(result.message),
      };
    } catch (e, s) {
      AppLogger.error('Opening a file failed', error: e, stackTrace: s);
      return const Err(ExportFailure());
    }
  }

  static Result<void> _openFailed(String message) {
    AppLogger.error('Opening a file failed: $message');
    return const Err(ExportFailure());
  }

  @override
  Future<Result<void>> share(
    String path, {
    required String mimeType,
    Rect? origin,
  }) async {
    try {
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(path, mimeType: mimeType)],
          sharePositionOrigin: origin,
        ),
      );
      return const Ok(null);
    } catch (e, s) {
      AppLogger.error('Sharing a file failed', error: e, stackTrace: s);
      return const Err(ExportFailure());
    }
  }
}
