import 'dart:io';
import 'dart:typed_data';

import 'package:adair_flutter_lib/utils/log.dart';
import 'package:adair_flutter_lib/wrappers/io_wrapper.dart';
import 'package:adair_flutter_lib/wrappers/path_provider_wrapper.dart';
import 'package:crypto/crypto.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path/path.dart';
import 'package:quiver/collection.dart';
import 'package:quiver/strings.dart';

import 'wrappers/image_compress_wrapper.dart';

class ImageManager {
  static var _instance = ImageManager._();

  static ImageManager get get => _instance;

  @visibleForTesting
  static void set(ImageManager manager) => _instance = manager;

  @visibleForTesting
  static void reset() => _instance = ImageManager._();

  ImageManager._();

  static const imgExtension = ".jpg";

  static const _dirNameImages = "2.0/images";
  static const _dirNameThumbs = "2.0/thumbs";

  static const _debug = false;
  static const _log = Log("ImageManager");

  static const _memoryCacheCapacity = 250;
  static const _imageCompressionQuality = 80;
  static const _thumbnailCompressionQuality = 50;

  /// A memory cache map of file name to [_CachedThumbnail] objects.
  final Map<String, _CachedThumbnail> _thumbnails = LinkedLruHashMap(
    maximumSize: _memoryCacheCapacity,
  );

  late String _imagePath;
  late String _cachePath;

  ImageCompressWrapper get _imageCompressWrapper => ImageCompressWrapper.get;

  Future<void> initialize() async {
    var imagesPath = await PathProviderWrapper.get.appDocumentsPath;
    _imagePath = "$imagesPath/$_dirNameImages";

    var cachePath = await PathProviderWrapper.get.temporaryPath;
    _cachePath = "$cachePath/$_dirNameThumbs";

    // Create directories if needed.
    await IoWrapper.get.directory(_imagePath).create(recursive: true);
    await IoWrapper.get.directory(_cachePath).create(recursive: true);
  }

  /// Returns a list of paths to all full images stored by Anglers' Log.
  Future<List<String>> get imageFiles {
    return IoWrapper.get
        .directory(_imagePath)
        .list()
        .where((e) => extension(e.path) == imgExtension)
        .map((e) => e.path)
        .toList();
  }

  String imagePath(String name) => "$_imagePath/$name";

  List<XFile> imageXFiles(List<String> names) =>
      names.map((e) => XFile(imagePath(e))).toList();

  File imageFile(String name) => IoWrapper.get.file(imagePath(name));

  /// Returns encoded image data with the given [fileName] at the given [size].
  /// If an image of [size] does not exist in the cache, the full image is
  /// returned.
  Future<Uint8List?> image({
    required String fileName,
    double? size,
    double? devicePixelRatio,
  }) async {
    if (isEmpty(fileName)) {
      return null;
    }

    var file = imageFile(fileName);

    // Return the correct thumbnail if it exists.
    var thumb = await _thumbnail(fileName, size, devicePixelRatio);
    if (thumb != null) {
      return thumb;
    }

    // Fallback on full image if thumbnail couldn't be created.
    if (await file.exists()) {
      return await file.readAsBytes();
    }

    // No image is available.
    return null;
  }

  /// Returns a map of file-to-encoded images for the given [names] of the given
  /// [size]. This method will attempt to get the image from thumbnail cache
  /// before falling back on the full image.
  ///
  /// If there are no images associated with the given [names], an empty map
  /// is returned.
  Future<Map<File, Uint8List>> images({
    required List<String> imageNames,
    double? size,
    double? devicePixelRatio,
  }) async {
    if (imageNames.isEmpty) {
      return {};
    }

    var result = <File, Uint8List>{};
    for (var fileName in imageNames) {
      _addToCache(fileName);

      var bytes = await image(
        fileName: fileName,
        size: size,
        devicePixelRatio: devicePixelRatio,
      );

      if (bytes != null) {
        result[imageFile(fileName)] = bytes;
      } else {
        _log.e(
          "Image $fileName doesn't exist in cache, and couldn't be "
          "created",
        );
      }
    }

    return result;
  }

  void _addToCache(String fileName) {
    _thumbnails.putIfAbsent(fileName, () => _CachedThumbnail(fileName));
  }

  /// Returns a list of file names that were saved to disk.
  ///
  /// Compresses the given image files, converts them to JPG format, and saves
  /// them to the app's sandbox if the file doesn't already exit.
  ///
  /// Files are named by the image's MD5 hash value to ensure uniqueness, and so
  /// that the same image isn't saved multiple times.
  Future<List<String>> save(List<File> files, {bool compress = true}) async {
    if (files.isEmpty) {
      return [];
    }

    var result = <String>[];

    for (var file in files) {
      // If the file already exists in the app's sandbox, don't copy it again.
      if (file.path.contains(_imagePath) && await file.exists()) {
        _log.d("File exists, nothing to do");
        result.add(basename(file.path));
        continue;
      }

      // The OS can clear a picked image from its cache directory before it's
      // saved, e.g. when the device is low on storage. There's nothing to
      // save, and the user can pick it again.
      if (!await file.exists()) {
        _log.w("Skipping image that no longer exists: ${file.path}");
        continue;
      }

      // Compress first, so image MD5 hashes are equal to existing files.
      List<int> jpgBytes;
      if (compress) {
        jpgBytes = await _compress(file, _imageCompressionQuality, null, null);
      } else {
        jpgBytes = await file.readAsBytes();
      }

      // Don't save an empty image; it would be attached to the entity, but
      // could never be displayed.
      if (jpgBytes.isEmpty) {
        _log.w("Skipping image that couldn't be read: ${file.path}");
        continue;
      }

      var digest = md5.convert(jpgBytes);
      var fileName = "${digest.toString()}$imgExtension";
      var newFile = imageFile(fileName);

      if (!await _writeBytes(jpgBytes, newFile)) {
        continue;
      }

      result.add(fileName);
      _addToCache(fileName);
    }

    return result;
  }

  /// Saves a file as-is. No renaming to MD5 hash, no compression, no conversion
  /// to JPG. This can be used to save images downloaded from the web, such as
  /// a static map image.
  ///
  /// Returns true if the file is saved; false otherwise.
  Future<bool> saveImageBytes(Uint8List bytes, String imageName) async {
    return _writeBytes(bytes, imageFile(imageName));
  }

  Future<bool> _writeBytes(List<int> bytes, File toFile) async {
    if (await toFile.exists()) {
      _log.d("File already exists, skipping save");
      return true;
    }

    _log.d("Saving image to ${toFile.path}");

    try {
      await toFile.writeAsBytes(bytes, flush: true);
      return true;
    } on FileSystemException catch (e) {
      _log.e("Error saving image to ${toFile.path}: $e}");
      return false;
    }
  }

  Future<Uint8List> _compress(
    File source,
    int quality,
    double? size,
    double? devicePixelRatio,
  ) async {
    // Callers check that source exists before compressing.
    double? pixels;
    if (size != null) {
      pixels = (devicePixelRatio ?? 1) * size;
    }
    var bytes = await _imageCompressWrapper.compress(
      source.path,
      quality,
      pixels?.round(),
    );
    return Uint8List.fromList(bytes ?? []);
  }

  /// Returns the image of a given [size] for the given [fileName], or null
  /// if one doesn't exist or an error occurs.
  ///
  /// If the image doesn't exist in the memory or file system cache,
  /// [_delegate.compress] is invoked and the result is saved to the file system
  /// and added to the memory cache.
  Future<Uint8List?> _thumbnail(
    String name,
    double? size,
    double? devicePixelRatio,
  ) async {
    if (isEmpty(name) || size == null) {
      return null;
    }

    var fileName = name;
    var cachedImage = _thumbnails[fileName];

    // If image exists in memory cache, return it.
    if (cachedImage != null && cachedImage.thumbnail(size) != null) {
      if (_debug) {
        _log.d("Thumbnail exists in memory cache");
      }
      return cachedImage.thumbnail(size);
    }

    cachedImage ??= _CachedThumbnail(fileName);

    // Create sized directory if it doesn't exist.
    var sizePath = "$_cachePath/${size.round()}";
    await IoWrapper.get.directory(sizePath).create(recursive: true);

    var thumbnail = IoWrapper.get.file("$sizePath/$fileName");
    if (!await thumbnail.exists()) {
      if (_debug) {
        _log.d("Thumbnail does not exist in file system, writing to file...");
      }

      try {
        var file = imageFile(fileName);

        if (!(await file.exists())) {
          _log.d("Can't create thumbnail from file that doesn't exist");
          return null;
        }

        var bytes = await _compress(
          imageFile(fileName),
          _thumbnailCompressionQuality,
          size,
          devicePixelRatio,
        );

        // Don't write an empty thumbnail, since it would be used as the
        // thumbnail from then on.
        if (bytes.isEmpty) {
          return null;
        }

        await thumbnail.writeAsBytes(bytes, flush: true);
      } on FileSystemException catch (e) {
        _log.e("Error writing thumbnail to ${thumbnail.path}: $e}");
        return null;
      } catch (e) {
        // Compression can fail natively, such as when the device is low on
        // storage. There's nothing to be done, and the caller falls back on
        // the full image.
        _log.w("Failed to compress thumbnail: $e");
        return null;
      }

      if (_debug) {
        _log.d("Thumbnail $fileName($size) written to file");
      }
    } else {
      if (_debug) {
        _log.d("Thumbnail exists in file system");
      }
    }

    // Update memory cache.
    cachedImage.put(size, await thumbnail.readAsBytes());
    _thumbnails[fileName] = cachedImage;

    // Log some useful memory impact data.
    if (_debug) {
      var totalBytes = 0;
      var totalImages = 0;
      for (var cachedThumb in _thumbnails.values) {
        totalBytes += cachedThumb.numberOfBytes;
        totalImages += cachedThumb.numberOfImages;
      }
      _log.d(
        "Cache size: images($totalImages), "
        "memory(${totalBytes / 1000 / 1000} MB)",
      );
    }

    return cachedImage.thumbnail(size);
  }
}

/// Stores image thumbnails of various sizes in memory as [Uint8List] objects.
class _CachedThumbnail {
  final String name;
  final Map<double, Uint8List> _thumbnails = {};

  _CachedThumbnail(this.name);

  void put(double size, Uint8List bytes) {
    _thumbnails[size] = bytes;
  }

  Uint8List? thumbnail(double size) => _thumbnails[size];

  int get numberOfBytes => _thumbnails.values.fold<int>(
    0,
    (previousValue, bytes) => previousValue += bytes.length,
  );

  int get numberOfImages => _thumbnails.length;
}
