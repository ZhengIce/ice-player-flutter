import 'package:demo/server_config_provider.dart';
import 'package:demo/services/music_library_storage.dart';
import 'package:demo/services/server_config_storage.dart';
import 'package:demo/services/webdav_client.dart';
import 'package:demo/widgets/app_icon_button.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class FolderPage extends StatefulWidget {
  final ServerConfig? config;

  const FolderPage({super.key, this.config});

  @override
  State<FolderPage> createState() => _FolderPageState();
}

class _FolderPageState extends State<FolderPage> {
  static const int _maxScanDepth = 3;
  static const Set<String> _audioExtensions = {
    'mp3',
    'flac',
    'wav',
    'm4a',
    'aac',
    'ogg',
    'ape',
    'alac',
  };

  WebDavClient? _client;
  final _libraryStorage = MusicLibraryStorage();
  String _basePath = '/';
  List<_BreadcrumbItem> _breadcrumbs = const [];
  List<WebDavFolder> _folders = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _selectionMode = false;
  String? _selectedPath;
  bool _isScanning = false;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _client?.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: Center(
          child: AppIconButton(
            icon: Icons.arrow_back,
            onPressed: _handleBack,
          ),
        ),
        title: const Text('文件夹'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppIconButton(
              icon: _actionIcon,
              onPressed: _handleActionPressed,
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          _buildBreadcrumb(),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Column(
                children: [
                  Container(
                    clipBehavior: Clip.hardEdge,
                    decoration: BoxDecoration(
                      color: Theme.of(context).cardColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: _buildFolderList(),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBreadcrumb() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: List.generate(_breadcrumbs.length, (index) {
            final item = _breadcrumbs[index];
            final isLast = index == _breadcrumbs.length - 1;
            return Row(
              children: [
                TextButton(
                  onPressed: _selectionMode
                      ? null
                      : () {
                          _enterPath(item.path);
                        },
                  child: Text(
                    item.name,
                    style: TextStyle(
                      color: isLast
                          ? Theme.of(context).textTheme.bodyLarge?.color
                          : Theme.of(context).primaryColor,
                    ),
                  ),
                ),
                if (!isLast)
                  Icon(
                    Icons.chevron_right,
                    size: 16,
                    color: Theme.of(context)
                        .iconTheme
                        .color
                        ?.withValues(alpha: 0.4),
                  ),
              ],
            );
          }),
        ),
      ),
    );
  }

  void _toggleSelectionMode() {
    setState(() {
      _selectionMode = !_selectionMode;
      if (!_selectionMode) {
        _selectedPath = null;
      }
    });
  }

  void _handleBack() {
    Navigator.of(context).pop();
  }

  IconData get _actionIcon {
    if (_selectionMode) {
      return _selectedPath == null ? Icons.close : Icons.check;
    }
    return Icons.checklist;
  }

  Future<void> _handleActionPressed() async {
    if (_isScanning) {
      return;
    }
    if (_selectionMode && _selectedPath != null) {
      await _handleScan();
      return;
    }
    _toggleSelectionMode();
  }

  Future<void> _handleScan() async {
    final client = _client;
    final targetPath = _selectedPath;
    if (client == null || targetPath == null) {
      return;
    }
    setState(() {
      _isScanning = true;
    });
    await _libraryStorage.saveScanRoot(targetPath);
    final progress = ValueNotifier<_ScanProgress>(
      _ScanProgress(path: targetPath, count: 0),
    );
    _showScanProgressDialog(progress);
    List<ScannedSong> songs = const [];
    try {
      songs = await _scanSongs(targetPath, client, progress);
    } finally {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }
    }
    if (!mounted) {
      return;
    }
    final confirmed = await _showScanResultDialog(songs.length);
    if (confirmed && mounted) {
      await _libraryStorage.saveSongs(songs);
      if (!mounted) {
        return;
      }
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
    if (mounted) {
      setState(() {
        _isScanning = false;
        _selectionMode = false;
        _selectedPath = null;
      });
    }
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final provider = context.read<ServerConfigProvider>();
    final config = widget.config ?? provider.config ?? await provider.load();
    if (!mounted) {
      return;
    }
    if (config == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = '未检测到服务器配置';
      });
      return;
    }
    final baseUri = _buildUri(config.address);
    if (baseUri == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = '服务器地址无效';
      });
      return;
    }
    _client?.close();
    _client = WebDavClient(
      baseUri: baseUri,
      username: config.username,
      password: config.password,
    );
    _basePath = _normalizeBasePath(baseUri.path);
    await _loadFolders(_basePath);
  }

  Future<void> _loadFolders(String path) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    final client = _client;
    if (client == null) {
      setState(() {
        _isLoading = false;
        _errorMessage = '未初始化连接';
      });
      return;
    }
    try {
      final folders = await client.listFolders(path);
      if (!mounted) {
        return;
      }
      setState(() {
        _folders = folders;
        _breadcrumbs = _buildBreadcrumbs(path);
        _isLoading = false;
        _selectionMode = false;
        _selectedPath = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _isLoading = false;
        _errorMessage = '获取文件夹失败';
      });
    }
  }

  void _enterPath(String path) {
    if (_selectionMode) {
      return;
    }
    _loadFolders(path);
  }

  List<_BreadcrumbItem> _buildBreadcrumbs(String path) {
    final relative = _stripBasePath(path);
    final segments = relative.split('/').where((item) => item.isNotEmpty).toList();
    final items = <_BreadcrumbItem>[
      _BreadcrumbItem(name: '根目录', path: _basePath),
    ];
    var current = '';
    for (final segment in segments) {
      current = '$current/$segment';
      final fullPath = _basePath == '/' ? current : '$_basePath$current';
      items.add(_BreadcrumbItem(name: segment, path: fullPath));
    }
    return items;
  }

  String _normalizeBasePath(String path) {
    final trimmed = path.trim();
    if (trimmed.isEmpty) {
      return '/';
    }
    final withLeading = trimmed.startsWith('/') ? trimmed : '/$trimmed';
    if (withLeading.length > 1 && withLeading.endsWith('/')) {
      return withLeading.substring(0, withLeading.length - 1);
    }
    return withLeading;
  }

  String _stripBasePath(String path) {
    if (_basePath == '/') {
      return path.startsWith('/') ? path.substring(1) : path;
    }
    if (path == _basePath) {
      return '';
    }
    if (path.startsWith('$_basePath/')) {
      return path.substring(_basePath.length + 1);
    }
    return path.startsWith('/') ? path.substring(1) : path;
  }

  Uri? _buildUri(String input) {
    try {
      final trimmed = input.trim();
      if (trimmed.isEmpty) {
        return null;
      }
      final hasScheme = trimmed.startsWith('http://') || trimmed.startsWith('https://');
      final normalized = hasScheme ? trimmed : 'https://$trimmed';
      return Uri.parse(normalized);
    } catch (_) {
      return null;
    }
  }

  Widget _buildFolderList() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return Center(
        child: Text(
          _errorMessage!,
          style: TextStyle(
            color: Theme.of(context).hintColor,
          ),
        ),
      );
    }
    if (_folders.isEmpty) {
      return Container(
        height: 200,
        alignment: Alignment.center,
        child: Text(
          '暂无文件夹',
          style: TextStyle(
            color: Theme.of(context).hintColor,
          ),
        ),
      );
    }
    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _folders.length,
      separatorBuilder: (context, index) => Divider(
        height: 1,
        color: Theme.of(context).dividerColor,
      ),
      itemBuilder: (context, index) {
        final folder = _folders[index];
        final selected = _selectedPath == folder.path;
        return ListTile(
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.folder_rounded,
              color: Theme.of(context).primaryColor,
              size: 24,
            ),
          ),
          title: Text(
            folder.name,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              fontSize: 16,
            ),
          ),
          trailing: _selectionMode
              ? Radio<String>(
                  value: folder.path,
                  groupValue: _selectedPath,
                  onChanged: (_) {
                    setState(() {
                      _selectedPath = _selectedPath == folder.path ? null : folder.path;
                    });
                  },
                )
              : Icon(
                  Icons.chevron_right,
                  color: Theme.of(context)
                      .iconTheme
                      .color
                      ?.withValues(alpha: 0.5),
                ),
          selected: selected,
          onTap: () {
            if (_selectionMode) {
              setState(() {
                _selectedPath = _selectedPath == folder.path ? null : folder.path;
              });
              return;
            }
            _enterPath(folder.path);
          },
        );
      },
    );
  }

  Future<List<ScannedSong>> _scanSongs(
    String rootPath,
    WebDavClient client,
    ValueNotifier<_ScanProgress> progress,
  ) async {
    final results = <ScannedSong>[];
    await _scanFolder(
      rootPath,
      1,
      client,
      results,
      progress,
    );
    return results;
  }

  Future<void> _scanFolder(
    String path,
    int depth,
    WebDavClient client,
    List<ScannedSong> results,
    ValueNotifier<_ScanProgress> progress,
  ) async {
    progress.value = _ScanProgress(path: path, count: results.length);
    final entries = await client.listEntries(path);
    for (final entry in entries) {
      if (entry.isCollection) {
        if (depth < _maxScanDepth) {
          await _scanFolder(entry.path, depth + 1, client, results, progress);
        }
        continue;
      }
      if (_isAudioFile(entry.name)) {
        results.add(ScannedSong(name: entry.name, path: entry.path));
        progress.value = _ScanProgress(path: path, count: results.length);
      }
    }
  }

  bool _isAudioFile(String name) {
    final lower = name.toLowerCase();
    final dotIndex = lower.lastIndexOf('.');
    if (dotIndex == -1 || dotIndex == lower.length - 1) {
      return false;
    }
    final ext = lower.substring(dotIndex + 1);
    return _audioExtensions.contains(ext);
  }

  void _showScanProgressDialog(ValueNotifier<_ScanProgress> progress) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return AlertDialog(
          title: const Text('正在扫描'),
          content: ValueListenableBuilder<_ScanProgress>(
            valueListenable: progress,
            builder: (context, value, child) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    '当前文件夹：${value.path}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Text('歌曲数量：${value.count}'),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<bool> _showScanResultDialog(int count) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('扫描完成'),
          content: Text('共找到 $count 首歌曲'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('取消'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('确定'),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }
}

class _ScanProgress {
  final String path;
  final int count;

  const _ScanProgress({
    required this.path,
    required this.count,
  });
}

class _BreadcrumbItem {
  final String name;
  final String path;

  const _BreadcrumbItem({
    required this.name,
    required this.path,
  });
}
