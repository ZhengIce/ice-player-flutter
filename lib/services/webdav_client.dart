import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class WebDavFolder {
  final String name;
  final String path;

  const WebDavFolder({
    required this.name,
    required this.path,
  });
}

class WebDavEntry {
  final String name;
  final String path;
  final bool isCollection;

  const WebDavEntry({
    required this.name,
    required this.path,
    required this.isCollection,
  });
}

class WebDavClient {
  final Uri baseUri;
  final String username;
  final String password;
  final http.Client _client;

  WebDavClient({
    required this.baseUri,
    required this.username,
    required this.password,
    http.Client? client,
  }) : _client = client ?? http.Client();

  Future<List<WebDavFolder>> listFolders(String path) async {
    final entries = await listEntries(path);
    final folders = entries
        .where((entry) => entry.isCollection)
        .map((entry) => WebDavFolder(name: entry.name, path: entry.path))
        .toList();
    folders.sort((a, b) => a.name.compareTo(b.name));
    return folders;
  }

  Future<List<WebDavEntry>> listEntries(String path) async {
    final target = _resolvePath(path);
    final request = http.Request('PROPFIND', target);
    request.headers.addAll({
      'Authorization': 'Basic ${_basicAuth()}',
      'Depth': '1',
    });
    final response = await _client.send(request);
    if (response.statusCode != 200 && response.statusCode != 207) {
      throw http.ClientException('status:${response.statusCode}', target);
    }
    final body = await response.stream.bytesToString();
    final document = XmlDocument.parse(body);
    final responses = document
        .descendants
        .whereType<XmlElement>()
        .where((element) => element.name.local == 'response');
    final entries = <WebDavEntry>[];
    final currentPath = _normalizePath(target.toString());
    for (final entry in responses) {
      final hrefElement = entry
          .descendants
          .whereType<XmlElement>()
          .firstWhere(
            (element) => element.name.local == 'href',
            orElse: () => XmlElement(XmlName('')),
          );
      if (hrefElement.name.local.isEmpty) {
        continue;
      }
      final href = hrefElement.innerText.trim();
      if (href.isEmpty) {
        continue;
      }
      final normalizedPath = _normalizePath(href);
      if (normalizedPath == null) {
        continue;
      }
      if (currentPath != null && _samePath(normalizedPath, currentPath)) {
        continue;
      }
      final isCollection = entry
          .descendants
          .whereType<XmlElement>()
          .any((element) => element.name.local == 'collection');
      final name = _folderName(normalizedPath);
      if (name.isEmpty) {
        continue;
      }
      entries.add(
        WebDavEntry(
          name: name,
          path: normalizedPath,
          isCollection: isCollection,
        ),
      );
    }
    return entries;
  }

  void close() {
    _client.close();
  }

  String _basicAuth() {
    return base64Encode(utf8.encode('$username:$password'));
  }

  Uri _resolvePath(String path) {
    final trimmed = path.trim();
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return Uri.parse(trimmed);
    }
    final normalized = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    final basePath = baseUri.path.endsWith('/')
        ? baseUri.path.substring(0, baseUri.path.length - 1)
        : baseUri.path;
    if (normalized == basePath || normalized.startsWith('$basePath/')) {
      return baseUri.replace(path: normalized);
    }
    final fullPath = '$basePath$normalized';
    return baseUri.replace(path: fullPath);
  }

  String? _normalizePath(String href) {
    try {
      final uri = Uri.parse(href);
      final path = uri.hasScheme ? uri.path : href;
      if (path.isEmpty) {
        return null;
      }
      return Uri.decodeComponent(path);
    } catch (_) {
      return null;
    }
  }

  String _folderName(String path) {
    final trimmed = path.endsWith('/') ? path.substring(0, path.length - 1) : path;
    final segments = trimmed.split('/');
    return segments.isEmpty ? '' : segments.last;
  }

  bool _samePath(String a, String b) {
    final normalizedA = a.endsWith('/') ? a : '$a/';
    final normalizedB = b.endsWith('/') ? b : '$b/';
    return normalizedA == normalizedB;
  }
}
