import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

class ScannedSong {
  final String name;
  final String path;

  const ScannedSong({
    required this.name,
    required this.path,
  });

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'path': path,
    };
  }

  static ScannedSong? fromJson(Map<String, dynamic> json) {
    final name = json['name'];
    final path = json['path'];
    if (name is! String || path is! String) {
      return null;
    }
    return ScannedSong(name: name, path: path);
  }
}

class MusicLibraryStorage {
  static final MusicLibraryStorage _instance = MusicLibraryStorage._();
  static final ValueNotifier<int> _version = ValueNotifier<int>(0);

  factory MusicLibraryStorage() => _instance;

  MusicLibraryStorage._();

  Database? _database;

  ValueListenable<int> get version => _version;

  Future<void> saveScanRoot(String scanPath) async {
    final db = await _openDatabase();
    await db.insert(
      'meta',
      {'key': 'scan_root', 'value': scanPath},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> saveSongs(List<ScannedSong> songs) async {
    final db = await _openDatabase();
    await db.transaction((txn) async {
      await txn.delete('songs');
      for (final song in songs) {
        await txn.insert(
          'songs',
          {'name': song.name, 'path': song.path},
        );
      }
    });
    _version.value++;
  }

  Future<List<ScannedSong>> loadSongs() async {
    final db = await _openDatabase();
    final rows = await db.query('songs', orderBy: 'id ASC');
    return rows
        .map((row) => ScannedSong(
              name: row['name'] as String? ?? '',
              path: row['path'] as String? ?? '',
            ))
        .where((song) => song.name.isNotEmpty && song.path.isNotEmpty)
        .toList();
  }

  Future<Database> _openDatabase() async {
    if (_database != null) {
      return _database!;
    }
    DatabaseFactory factory = databaseFactory;
    String dbPath;
    try {
      dbPath = path.join(await factory.getDatabasesPath(), 'music_library.db');
    } on MissingPluginException {
      sqfliteFfiInit();
      factory = databaseFactoryFfi;
      dbPath = path.join(await factory.getDatabasesPath(), 'music_library.db');
    }
    _database = await factory.openDatabase(
      dbPath,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, version) async {
          await db.execute(
            'CREATE TABLE songs (id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT NOT NULL, path TEXT NOT NULL)',
          );
          await db.execute(
            'CREATE TABLE meta (key TEXT PRIMARY KEY, value TEXT NOT NULL)',
          );
        },
      ),
    );
    return _database!;
  }
}
