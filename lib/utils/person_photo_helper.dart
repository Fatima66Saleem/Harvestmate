import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:path/path.dart' as p;

class PersonPhotoHelper {
  static Future<String> _photosDir() async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(base.path, 'person_photos'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir.path;
  }

  static Future<String?> savePhotoBytes(List<int> bytes, String prefix) async {
    if (bytes.isEmpty) return null;
    final dir = await _photosDir();
    final file = File(p.join(dir, '${prefix}_${DateTime.now().millisecondsSinceEpoch}.jpg'));
    await file.writeAsBytes(bytes, flush: true);
    return file.path;
  }

  static Future<String?> pickPersonPhoto(BuildContext context) async {
    final source = await showDialog<ImageSource>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Photo'),
        actions: [
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.gallery),
            icon: const Icon(Icons.photo_library),
            label: const Text('Gallery'),
          ),
          TextButton.icon(
            onPressed: () => Navigator.pop(ctx, ImageSource.camera),
            icon: const Icon(Icons.camera_alt),
            label: const Text('Camera'),
          ),
        ],
      ),
    );
    if (source == null) return null;

    final picked = await ImagePicker().pickImage(source: source, imageQuality: 75);
    if (picked == null) return null;

    final dir = await _photosDir();
    final dest = File(p.join(dir, 'pick_${DateTime.now().millisecondsSinceEpoch}.jpg'));
    await File(picked.path).copy(dest.path);
    return dest.path;
  }

  static bool isRemoteUrl(String? path) {
    return path != null && (path.startsWith('http://') || path.startsWith('https://'));
  }

  static bool hasPhoto(String? path) {
    return path != null && path.isNotEmpty && (isRemoteUrl(path) || File(path).existsSync());
  }

  static void showFullScreen(BuildContext context, dynamic imageFileOrPath) {
    final isRemote = imageFileOrPath is String && isRemoteUrl(imageFileOrPath);
    File? file;
    if (!isRemote) {
      if (imageFileOrPath is File) {
        file = imageFileOrPath;
      } else if (imageFileOrPath is String) {
        if (imageFileOrPath.isNotEmpty) {
          file = File(imageFileOrPath);
        }
      }
      if (file == null || !file.existsSync()) return;
    }

    Navigator.of(context).push(
      PageRouteBuilder(
        opaque: false,
        barrierDismissible: true,
        barrierColor: Colors.black.withValues(alpha: 0.9),
        pageBuilder: (context, _, _) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: Stack(
              children: [
                Positioned.fill(
                  child: InteractiveViewer(
                    panEnabled: true,
                    minScale: 0.5,
                    maxScale: 4.0,
                    child: Center(
                      child: isRemote
                          ? Image.network(
                              imageFileOrPath,
                              fit: BoxFit.contain,
                              loadingBuilder: (context, child, loadingProgress) {
                                if (loadingProgress == null) return child;
                                return const Center(child: CircularProgressIndicator(color: Color(0xFF2E7D32)));
                              },
                              errorBuilder: (context, error, stackTrace) =>
                                  const Icon(Icons.broken_image, size: 64, color: Colors.white),
                            )
                          : Image.file(
                              file!,
                              fit: BoxFit.contain,
                            ),
                    ),
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 16,
                  right: 16,
                  child: ClipOval(
                    child: Material(
                      color: Colors.black54,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        child: const Padding(
                          padding: EdgeInsets.all(8.0),
                          child: Icon(Icons.close, color: Colors.white, size: 28),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  static Widget avatar({
    required String? photoPath,
    required String name,
    required Color color,
    double size = 55,
    double fontSize = 22,
  }) {
    if (hasPhoto(photoPath)) {
      final isRemote = isRemoteUrl(photoPath);
      return Builder(
        builder: (context) => GestureDetector(
          onTap: () => showFullScreen(context, photoPath),
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: ClipOval(
              child: isRemote
                  ? Image.network(
                      photoPath!,
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: color.withValues(alpha: 0.1),
                        child: Icon(Icons.person_rounded, size: size * 0.5, color: color),
                      ),
                    )
                  : Image.file(
                      File(photoPath!),
                      width: size,
                      height: size,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                        color: color.withValues(alpha: 0.1),
                        child: Icon(Icons.person_rounded, size: size * 0.5, color: color),
                      ),
                    ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: [color, color.withValues(alpha: 0.7)]),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.bold, color: Colors.white),
      ),
    );
  }

  static Widget photoPickerTile({
    required BuildContext context,
    required String? photoPath,
    required VoidCallback onPick,
    required VoidCallback? onRemove,
    String addLabel = 'Add Photo',
    String changeLabel = 'Change Photo',
  }) {
    final has = hasPhoto(photoPath);
    final isRemote = isRemoteUrl(photoPath);
    return Center(
      child: Column(
        children: [
          GestureDetector(
            onTap: onPick,
            child: Stack(
              children: [
                has
                    ? ClipOval(
                        child: isRemote
                            ? Image.network(
                                photoPath!,
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                              )
                            : Image.file(
                                File(photoPath!),
                                width: 96,
                                height: 96,
                                fit: BoxFit.cover,
                              ),
                      )
                    : Container(
                        width: 96,
                        height: 96,
                        decoration: BoxDecoration(
                          color: Colors.grey.withValues(alpha: 0.15),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.35)),
                        ),
                        child: const Icon(Icons.add_a_photo, size: 36, color: Colors.grey),
                      ),
                Positioned(
                  right: 0,
                  bottom: 0,
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: Color(0xFF2E7D32), shape: BoxShape.circle),
                    child: const Icon(Icons.edit, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(has ? changeLabel : addLabel, style: const TextStyle(fontSize: 13, color: Color(0xFF2E7D32))),
          if (has && onRemove != null) ...[
            const SizedBox(height: 4),
            TextButton(
              onPressed: onRemove,
              child: const Text('Remove', style: TextStyle(color: Colors.red)),
            ),
          ],
        ],
      ),
    );
  }
}
