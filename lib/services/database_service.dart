import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../models/clothing_item.dart';

class DatabaseService {
  DatabaseService._();
  static final DatabaseService instance = DatabaseService._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final directory = await getApplicationDocumentsDirectory();
    final path = join(directory.path, 'outfitin.db');

    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE clothes (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            nama TEXT NOT NULL,
            kategori TEXT NOT NULL,
            jenis TEXT NOT NULL,
            warna_utama TEXT NOT NULL,
            warna_pendukung TEXT NOT NULL,
            motif TEXT NOT NULL,
            bahan_perkiraan TEXT NOT NULL,
            gaya TEXT NOT NULL,
            formalitas INTEGER NOT NULL,
            cocok_cuaca TEXT NOT NULL,
            cocok_acara TEXT NOT NULL,
            catatan TEXT NOT NULL,
            path_foto TEXT NOT NULL,
            dibuat_pada TEXT NOT NULL,
            terakhir_dipakai TEXT
          )
        ''');
      },
    );
  }

  Future<int> insertClothing(ClothingItem item) async {
    final db = await database;
    return db.insert(
      'clothes',
      item.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<ClothingItem>> getAllClothing() async {
    final db = await database;
    final rows = await db.query('clothes', orderBy: 'dibuat_pada DESC');
    return rows.map(ClothingItem.fromMap).toList();
  }

  Future<int> updateClothing(ClothingItem item) async {
    final db = await database;
    return db.update(
      'clothes',
      item.toMap(),
      where: 'id = ?',
      whereArgs: [item.id],
    );
  }

  Future<int> deleteClothing(int id) async {
    final db = await database;
    return db.delete('clothes', where: 'id = ?', whereArgs: [id]);
  }

  Future<int> getClothingCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) AS jumlah FROM clothes');
    return Sqflite.firstIntValue(result) ?? 0;
  }
}
