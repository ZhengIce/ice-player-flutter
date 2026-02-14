import 'package:demo/services/music_library_storage.dart';
import 'package:demo/utils/path_utils.dart';
import 'package:demo/widgets/app_icon_button.dart';
import 'package:demo/widgets/mini_player.dart';
import 'package:flutter/material.dart';
import 'package:demo/playback_controller.dart';
import 'package:provider/provider.dart';

class MusicListPage extends StatefulWidget {
  const MusicListPage({super.key});

  @override
  State<MusicListPage> createState() => _MusicListPageState();
}

class _MusicListPageState extends State<MusicListPage> {
  bool _shuffleMode = true;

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
            onPressed: () => Navigator.of(context).pop(),
          ),
        ),
        title: const Text('音乐'),
        centerTitle: true,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: AppIconButton(
              icon: Icons.search,
              onPressed: () {},
            ),
          ),
        ],
      ),
      body: ValueListenableBuilder<int>(
        valueListenable: MusicLibraryStorage().version,
        builder: (context, value, child) {
          return FutureBuilder<List<ScannedSong>>(
            future: MusicLibraryStorage().loadSongs(),
            builder: (context, snapshot) {
              final songs = snapshot.data ?? const [];
              return Column(
                children: [
                  _buildActionBar(context, songs),
                  Expanded(
                    child: songs.isEmpty
                        ? Center(
                            child: Text(
                              '暂无音乐',
                              style: TextStyle(
                                color: Theme.of(context).hintColor,
                              ),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                            itemCount: songs.length,
                            separatorBuilder: (context, index) => Divider(
                              height: 16,
                              color: Theme.of(context).dividerColor,
                            ),
                            itemBuilder: (context, index) {
                              final song = songs[index];
                              return _MusicListItem(
                                song: song,
                                onTap: () {
                                  context.read<PlaybackController>().setPlaylist(
                                        songs,
                                        startIndex: index,
                                      );
                                },
                              );
                            },
                          ),
                  ),
                ],
              );
            },
          );
        },
      ),
      bottomNavigationBar: const SafeArea(
        child: MiniPlayer(),
      ),
    );
  }

  Widget _buildActionBar(BuildContext context, List<ScannedSong> songs) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Theme.of(context).cardColor,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            GestureDetector(
              onTap: () {
                if (songs.isEmpty) {
                  return;
                }
                final startIndex = _shuffleMode
                    ? DateTime.now().millisecondsSinceEpoch % songs.length
                    : 0;
                context.read<PlaybackController>().setPlaylist(
                      songs,
                      startIndex: startIndex,
                    );
              },
              child: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.play_arrow,
                  color: Colors.white,
                ),
              ),
            ),
            const SizedBox(width: 12),
            GestureDetector(
              onTap: () {
                setState(() {
                  _shuffleMode = !_shuffleMode;
                });
              },
              child: Text(
                _shuffleMode ? '随机播放' : '全部播放',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const Spacer(),
            AppIconButton(
              icon: Icons.my_location,
              onPressed: () {},
            ),
            const SizedBox(width: 8),
            AppIconButton(
              icon: Icons.checklist,
              onPressed: () {},
            ),
          ],
        ),
      ),
    );
  }
}

class _MusicListItem extends StatelessWidget {
  final ScannedSong song;
  final VoidCallback onTap;

  const _MusicListItem({
    required this.song,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.music_note,
              color: Theme.of(context).primaryColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  PathUtils.getFileNameFromPath(song.path),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  '未知',
                  style: TextStyle(
                    fontSize: 12,
                    color: Theme.of(context).hintColor,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.favorite_border,
              color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
            ),
            onPressed: () {},
          ),
          IconButton(
            icon: Icon(
              Icons.more_horiz,
              color: Theme.of(context).iconTheme.color?.withValues(alpha: 0.6),
            ),
            onPressed: () {},
          ),
        ],
      ),
    );
  }
}
