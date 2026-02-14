
class PathUtils {
  static String getFileNameFromPath(String path) {
    final trimmed = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    final segments = trimmed.split('/').where((item) => item.isNotEmpty).toList();
    if (segments.isNotEmpty) {
      return segments.last;
    }
    return '未知';
  }

  static String getFolderNameFromPath(String path) {
    final trimmed = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    final segments = trimmed.split('/').where((item) => item.isNotEmpty).toList();
    if (segments.length >= 2) {
      return segments[segments.length - 2];
    }
    if (segments.isNotEmpty) {
      return segments.last;
    }
    return '未知';
  }
}
