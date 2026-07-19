import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

/// Manages local product images for the SQLite demo.
///
/// Never stores BLOBs. Copies picked files to app documents,
/// returns `local://` URIs for storage in the DB image_path column.
class LocalImageStorage {
  LocalImageStorage._();

  static const _scheme = 'local://';
  static const _productDir = 'products';

  /// Pick from gallery and save to app storage. Returns the managed path.
  static Future<String?> pickAndSave(ImageSource source) async {
    final picker = ImagePicker();
    final xFile = await picker.pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 85,
    );
    if (xFile == null) return null;

    try {
      final dir = await _ensureProductDir();
      final ext = p.extension(xFile.name).isNotEmpty
          ? p.extension(xFile.name)
          : '.jpg';
      final name = 'product_${DateTime.now().millisecondsSinceEpoch}$ext';
      final dest = File(p.join(dir.path, name));
      await File(xFile.path).copy(dest.path);

      final storedPath = '$_scheme$_productDir/$name';
      debugPrint('[IMAGE_SAVED] $storedPath');
      return storedPath;
    } catch (error, stackTrace) {
      debugPrint('[IMAGE_SAVE_ERROR] $error');
      debugPrint('[IMAGE_STACK] $stackTrace');
      return null;
    }
  }

  /// Resolve a managed local path to an absolute file path.
  /// Returns null if the file doesn't exist.
  static Future<String?> resolvePath(String? storedPath) async {
    if (storedPath == null) return null;
    if (!storedPath.startsWith(_scheme)) return null;
    final relative = storedPath.substring(_scheme.length);
    final dir = await getApplicationDocumentsDirectory();
    final full = p.join(dir.path, relative);
    final file = File(full);
    if (!await file.exists()) return null;
    return full;
  }

  /// Check if a path is a local managed path.
  static bool isLocalPath(String? path) {
    if (path == null) return false;
    return path.startsWith(_scheme);
  }

  /// Delete a local image file. Safe — only deletes managed paths.
  static Future<void> deleteIfManaged(String? storedPath) async {
    if (storedPath == null) return;
    if (!storedPath.startsWith(_scheme)) return;
    final full = await resolvePath(storedPath);
    if (full != null) {
      try {
        await File(full).delete();
        debugPrint('[IMAGE_DELETED] $storedPath');
      } catch (error) {
        debugPrint('[IMAGE_DELETE_ERROR] $error');
      }
    }
  }

  /// Clean up an uncommitted image file (e.g., user cancelled or picked another).
  /// Never call for images that have been saved to the DB.
  static Future<void> cleanupUncommitted(String? storedPath) async {
    if (storedPath == null) return;
    await deleteIfManaged(storedPath);
  }

  static Future<Directory> _ensureProductDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, _productDir));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }
}

/// Tracks a newly-picked image path that has NOT yet been saved to DB.
/// Call [commit] after successful save; call [dispose] on cancel/revert/dispose.
class PendingImageTracker {
  String? _pendingPath;
  bool _committed = false;

  /// Register a newly-picked managed path (replaces any previous pending path).
  void set(String? newPath) {
    _cleanupPending();
    _pendingPath = newPath;
    _committed = false;
  }

  /// Mark the current pending path as saved to DB — do NOT delete it.
  void commit() {
    _committed = true;
  }

  /// Clean up the pending path if it was never committed.
  Future<void> dispose() async {
    if (!_committed && _pendingPath != null) {
      await LocalImageStorage.deleteIfManaged(_pendingPath);
    }
    _pendingPath = null;
    _committed = false;
  }

  /// Awaitable cleanup — call from Cancel/Revert buttons before pop.
  Future<void> cleanup() => dispose();

  String? get current => _pendingPath;
  bool get isCommitted => _committed;

  Future<void> _cleanupPending() async {
    if (!_committed && _pendingPath != null) {
      await LocalImageStorage.deleteIfManaged(_pendingPath);
      _pendingPath = null;
    }
  }
}
