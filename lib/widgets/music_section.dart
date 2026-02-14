import 'dart:math';

import 'package:demo/pages/music_list_page.dart';
import 'package:demo/services/music_library_storage.dart';
import 'package:demo/utils/path_utils.dart';
import 'package:flutter/material.dart';

class MusicSection extends StatelessWidget {
  const MusicSection({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ValueListenableBuilder<int>(
        valueListenable: MusicLibraryStorage().version,
        builder: (context, value, child) {
          return FutureBuilder<List<ScannedSong>>(
            future: MusicLibraryStorage().loadSongs(),
            builder: (context, snapshot) {
              final songs = snapshot.data ?? const [];
              final displaySongs = _pickRandomSongs(songs, 3);
              return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      '音乐',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const MusicListPage(),
                        ),
                      );
                    },
                    child: Text(
                      '更多',
                      style: TextStyle(
                        color: Theme.of(context).primaryColor,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (displaySongs.isEmpty)
                Text(
                  '暂无音乐',
                  style: TextStyle(
                    color: Theme.of(context).hintColor,
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < displaySongs.length; i++) ...[
                      _MusicRow(song: displaySongs[i]),
                      if (i != displaySongs.length - 1)
                        Divider(
                          height: 16,
                          color: Theme.of(context).dividerColor,
                        ),
                    ],
                  ],
                ),
            ],
          );
            },
          );
        },
      ),
    );
  }

  List<ScannedSong> _pickRandomSongs(List<ScannedSong> songs, int max) {
    if (songs.isEmpty) {
      return const [];
    }
    final copy = List<ScannedSong>.from(songs);
    copy.shuffle(Random());
    return copy.take(max).toList();
  }
}

class _MusicRow extends StatelessWidget {
  final ScannedSong song;

  const _MusicRow({required this.song});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Theme.of(context).primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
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
                PathUtils.getFolderNameFromPath(song.path),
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
      ],
    );
  }
}
