// SQLite Veritabanı Yöneticisi
// Bu sınıf tüm veritabanı işlemlerini yönetir
// Singleton pattern kullanarak tek bir veritabanı bağlantısı sağlar

import 'dart:io' show Platform;
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

// Model sınıflarını import et
import '../models/diary_entry.dart';
import '../models/note.dart';
import '../models/plan.dart';

class DatabaseHelper {
  // Singleton pattern için static instance
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  static Database? _database;

  // Factory constructor - her zaman aynı instance'ı döndürür
  factory DatabaseHelper() => _instance;
  
  // Private constructor
  DatabaseHelper._internal();

  // Veritabanı adı ve versiyonu
  static const String _databaseName = 'daily_planner.db';
  static const int _databaseVersion = 1;

  // Tablo isimleri
  static const String tableDiary = 'diary_entries';
  static const String tableNotes = 'notes';
  static const String tablePlans = 'plans';

  // Veritabanı instance'ını döndüren getter
  Future<Database> get database async {
    // Eğer veritabanı zaten varsa, onu döndür
    if (_database != null) return _database!;
    
    // Yoksa yeni veritabanı oluştur
    _database = await _initDatabase();
    return _database!;
  }

  // Veritabanını başlatan private method
  Future<Database> _initDatabase() async {
    String path;
    
    if (kIsWeb) {
      // Web için basit bir yol kullan
      path = _databaseName;
      print('Web veritabanı: $path');
    } else {
      // Mobile/Desktop için normal path_provider kullan
      final documentsDirectory = await getApplicationDocumentsDirectory();
      path = join(documentsDirectory.path, _databaseName);
      print('Veritabanı yolu: $path');
    }
    
    // Veritabanını oluştur/aç
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate, // İlk kez oluşturulduğunda çalışacak
      onUpgrade: _onUpgrade, // Versiyon yükseldiğinde çalışacak
    );
  }

  // Veritabanı ilk kez oluşturulduğunda çalışan method
  Future<void> _onCreate(Database db, int version) async {
    print('Veritabanı tabloları oluşturuluyor...'); // Debug için log
    
    // Günlük girişleri tablosunu oluştur
    await db.execute('''
      CREATE TABLE $tableDiary (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        photo_path TEXT,
        created_date TEXT NOT NULL,
        updated_date TEXT NOT NULL
      )
    ''');

    // Notlar tablosunu oluştur
    await db.execute('''
      CREATE TABLE $tableNotes (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        content TEXT NOT NULL,
        category TEXT NOT NULL,
        created_date TEXT NOT NULL,
        updated_date TEXT NOT NULL
      )
    ''');

    // Planlar tablosunu oluştur
    await db.execute('''
      CREATE TABLE $tablePlans (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        title TEXT NOT NULL,
        description TEXT NOT NULL,
        plan_type TEXT NOT NULL,
        target_date TEXT NOT NULL,
        custom_status_color TEXT,
        is_completed INTEGER NOT NULL DEFAULT 0,
        created_date TEXT NOT NULL,
        updated_date TEXT NOT NULL
      )
    ''');

    print('Tüm tablolar başarıyla oluşturuldu!'); // Debug için log

    // Demo veriler ekle (isteğe bağlı)
    await _insertDemoData(db);
  }

  // Veritabanı versiyonu yükseldiğinde çalışan method
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    print('Veritabanı güncelleniyor: $oldVersion -> $newVersion'); // Debug için log
    // Burada versiyon değişikliklerine göre migration işlemleri yapılabilir
    
    if (oldVersion < 2) {
      // Örneğin versiyon 2'de yeni bir tablo eklenecekse burada yapılır
      // await db.execute('ALTER TABLE ... ADD COLUMN ...');
    }
  }

  // Demo veriler ekleme (ilk kurulumda örnek veriler için)
  Future<void> _insertDemoData(Database db) async {
    print('Demo veriler ekleniyor...'); // Debug için log
    
    final now = DateTime.now();
    
    // Demo günlük girişleri
    await db.insert(tableDiary, {
      'title': 'İlk Günlük Girişim',
      'content': 'Bugün yeni günlük uygulamımı kullanmaya başladım. Çok heyecanlıyım!',
      'photo_path': null,
      'created_date': now.subtract(Duration(days: 1)).toIso8601String(),
      'updated_date': now.subtract(Duration(days: 1)).toIso8601String(),
    });

    await db.insert(tableDiary, {
      'title': 'Harika Bir Gün',
      'content': 'Bugün arkadaşlarımla çok güzel vakit geçirdik. Yeni projem de ilerliyor.',
      'photo_path': null,
      'created_date': now.toIso8601String(),
      'updated_date': now.toIso8601String(),
    });

    // Demo notlar
    await db.insert(tableNotes, {
      'title': 'Alışveriş Listesi',
      'content': 'Ekmek, süt, yumurta, domates, soğan, pirinç, makarna',
      'category': 'Alışveriş',
      'created_date': now.subtract(Duration(hours: 2)).toIso8601String(),
      'updated_date': now.subtract(Duration(hours: 2)).toIso8601String(),
    });

    await db.insert(tableNotes, {
      'title': 'Toplantı Notları',
      'content': 'Proje ilerleyişi: %75 tamamlandı. Pazartesi son revizyonlar yapılacak.',
      'category': 'İş',
      'created_date': now.subtract(Duration(hours: 5)).toIso8601String(),
      'updated_date': now.subtract(Duration(hours: 5)).toIso8601String(),
    });

    // Demo planlar
    await db.insert(tablePlans, {
      'title': 'Sabah Koşusu',
      'description': 'Her gün sabah 7:00-8:00 arası koşu yapmak',
      'plan_type': 'daily',
      'target_date': now.add(Duration(days: 1)).toIso8601String(),
      'custom_status_color': '#3B82F6',
      'is_completed': 0,
      'created_date': now.toIso8601String(),
      'updated_date': now.toIso8601String(),
    });

    await db.insert(tablePlans, {
      'title': 'Kitap Bitir',
      'description': 'Atomic Habits kitabını bu hafta sonuna kadar bitirmek',
      'plan_type': 'weekly',
      'target_date': now.add(Duration(days: 7)).toIso8601String(),
      'custom_status_color': '#10B981',
      'is_completed': 0,
      'created_date': now.toIso8601String(),
      'updated_date': now.toIso8601String(),
    });

    print('Demo veriler başarıyla eklendi!'); // Debug için log
  }

  // ========== GÜNLÜK İŞLEMLERİ ==========

  // Yeni günlük girişi ekleme
  Future<int> insertDiaryEntry(DiaryEntry entry) async {
    try {
      final db = await database;
      final id = await db.insert(tableDiary, entry.toMap());
      print('Yeni günlük girişi eklendi: ID $id'); // Debug için log
      return id;
    } catch (e) {
      print('Günlük girişi ekleme hatası: $e'); // Hata logu
      rethrow;
    }
  }

  // Tüm günlük girişlerini getirme
  Future<List<DiaryEntry>> getAllDiaryEntries() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tableDiary,
        orderBy: 'created_date DESC', // En yeniler önce
      );
      
      return List.generate(maps.length, (i) {
        return DiaryEntry.fromMap(maps[i]);
      });
    } catch (e) {
      print('Günlük girişleri getirme hatası: $e'); // Hata logu
      return [];
    }
  }

  // Günlük girişi güncelleme
  Future<int> updateDiaryEntry(DiaryEntry entry) async {
    try {
      final db = await database;
      final updatedEntry = entry.copyWith(updatedDate: DateTime.now());
      final result = await db.update(
        tableDiary,
        updatedEntry.toMap(),
        where: 'id = ?',
        whereArgs: [entry.id],
      );
      print('Günlük girişi güncellendi: ID ${entry.id}'); // Debug için log
      return result;
    } catch (e) {
      print('Günlük girişi güncelleme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // Günlük girişi silme
  Future<int> deleteDiaryEntry(int id) async {
    try {
      final db = await database;
      final result = await db.delete(
        tableDiary,
        where: 'id = ?',
        whereArgs: [id],
      );
      print('Günlük girişi silindi: ID $id'); // Debug için log
      return result;
    } catch (e) {
      print('Günlük girişi silme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // ========== NOT İŞLEMLERİ ==========

  // Yeni not ekleme
  Future<int> insertNote(Note note) async {
    try {
      final db = await database;
      final id = await db.insert(tableNotes, note.toMap());
      print('Yeni not eklendi: ID $id'); // Debug için log
      return id;
    } catch (e) {
      print('Not ekleme hatası: $e'); // Hata logu
      rethrow;
    }
  }

  // Tüm notları getirme
  Future<List<Note>> getAllNotes() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tableNotes,
        orderBy: 'updated_date DESC', // En yeni güncellenmiş önce
      );
      
      return List.generate(maps.length, (i) {
        return Note.fromMap(maps[i]);
      });
    } catch (e) {
      print('Notları getirme hatası: $e'); // Hata logu
      return [];
    }
  }

  // Kategoriye göre notları getirme
  Future<List<Note>> getNotesByCategory(String category) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tableNotes,
        where: 'category = ?',
        whereArgs: [category],
        orderBy: 'updated_date DESC',
      );
      
      return List.generate(maps.length, (i) {
        return Note.fromMap(maps[i]);
      });
    } catch (e) {
      print('Kategori notlarını getirme hatası: $e'); // Hata logu
      return [];
    }
  }

  // Not güncelleme
  Future<int> updateNote(Note note) async {
    try {
      final db = await database;
      final updatedNote = note.copyWith(updatedDate: DateTime.now());
      final result = await db.update(
        tableNotes,
        updatedNote.toMap(),
        where: 'id = ?',
        whereArgs: [note.id],
      );
      print('Not güncellendi: ID ${note.id}'); // Debug için log
      return result;
    } catch (e) {
      print('Not güncelleme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // Not silme
  Future<int> deleteNote(int id) async {
    try {
      final db = await database;
      final result = await db.delete(
        tableNotes,
        where: 'id = ?',
        whereArgs: [id],
      );
      print('Not silindi: ID $id'); // Debug için log
      return result;
    } catch (e) {
      print('Not silme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // ========== PLAN İŞLEMLERİ ==========

  // Yeni plan ekleme
  Future<int> insertPlan(Plan plan) async {
    try {
      final db = await database;
      final id = await db.insert(tablePlans, plan.toMap());
      print('Yeni plan eklendi: ID $id'); // Debug için log
      return id;
    } catch (e) {
      print('Plan ekleme hatası: $e'); // Hata logu
      rethrow;
    }
  }

  // Tüm planları getirme
  Future<List<Plan>> getAllPlans() async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tablePlans,
        orderBy: 'target_date ASC', // Hedef tarihe göre sırala
      );
      
      return List.generate(maps.length, (i) {
        return Plan.fromMap(maps[i]);
      });
    } catch (e) {
      print('Planları getirme hatası: $e'); // Hata logu
      return [];
    }
  }

  // Plan türüne göre planları getirme
  Future<List<Plan>> getPlansByType(PlanType planType) async {
    try {
      final db = await database;
      final typeString = planType.toString().split('.').last; // enum'dan string'e çevir
      final List<Map<String, dynamic>> maps = await db.query(
        tablePlans,
        where: 'plan_type = ?',
        whereArgs: [typeString],
        orderBy: 'target_date ASC',
      );
      
      return List.generate(maps.length, (i) {
        return Plan.fromMap(maps[i]);
      });
    } catch (e) {
      print('Tip planlarını getirme hatası: $e'); // Hata logu
      return [];
    }
  }

  // Plan güncelleme
  Future<int> updatePlan(Plan plan) async {
    try {
      final db = await database;
      final updatedPlan = plan.copyWith(updatedDate: DateTime.now());
      final result = await db.update(
        tablePlans,
        updatedPlan.toMap(),
        where: 'id = ?',
        whereArgs: [plan.id],
      );
      print('Plan güncellendi: ID ${plan.id}'); // Debug için log
      return result;
    } catch (e) {
      print('Plan güncelleme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // Planı tamamlandı/tamamlanmadı olarak işaretle
  Future<int> togglePlanCompletion(int planId) async {
    try {
      final db = await database;
      
      // Önce mevcut durumu al
      final List<Map<String, dynamic>> result = await db.query(
        tablePlans,
        where: 'id = ?',
        whereArgs: [planId],
        limit: 1,
      );
      
      if (result.isEmpty) return 0;
      
      final currentCompleted = result.first['is_completed'] == 1;
      final newCompleted = !currentCompleted;
      
      final updateResult = await db.update(
        tablePlans,
        {
          'is_completed': newCompleted ? 1 : 0,
          'updated_date': DateTime.now().toIso8601String(),
        },
        where: 'id = ?',
        whereArgs: [planId],
      );
      
      print('Plan durumu değiştirildi: ID $planId, Tamamlandı: $newCompleted'); // Debug için log
      return updateResult;
    } catch (e) {
      print('Plan durumu değiştirme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // Plan silme
  Future<int> deletePlan(int id) async {
    try {
      final db = await database;
      final result = await db.delete(
        tablePlans,
        where: 'id = ?',
        whereArgs: [id],
      );
      print('Plan silindi: ID $id'); // Debug için log
      return result;
    } catch (e) {
      print('Plan silme hatası: $e'); // Hata logu
      return 0;
    }
  }

  // ========== ARAMA İŞLEMLERİ ==========

  // Günlük girişlerinde arama
  Future<List<DiaryEntry>> searchDiaryEntries(String query) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tableDiary,
        where: 'title LIKE ? OR content LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'created_date DESC',
      );
      
      return List.generate(maps.length, (i) {
        return DiaryEntry.fromMap(maps[i]);
      });
    } catch (e) {
      print('Günlük arama hatası: $e'); // Hata logu
      return [];
    }
  }

  // Notlarda arama
  Future<List<Note>> searchNotes(String query) async {
    try {
      final db = await database;
      final List<Map<String, dynamic>> maps = await db.query(
        tableNotes,
        where: 'title LIKE ? OR content LIKE ?',
        whereArgs: ['%$query%', '%$query%'],
        orderBy: 'updated_date DESC',
      );
      
      return List.generate(maps.length, (i) {
        return Note.fromMap(maps[i]);
      });
    } catch (e) {
      print('Not arama hatası: $e'); // Hata logu
      return [];
    }
  }

  // ========== VERITABANI TEMİZLEME ==========

  // Veritabanını kapatma
  Future<void> closeDatabase() async {
    final db = await database;
    await db.close();
    _database = null;
    print('Veritabanı kapatıldı'); // Debug için log
  }

  // Tüm verileri silme (dikkatli kullanım!)
  Future<void> clearAllData() async {
    try {
      final db = await database;
      await db.delete(tableDiary);
      await db.delete(tableNotes);
      await db.delete(tablePlans);
      print('Tüm veriler silindi!'); // Debug için log
    } catch (e) {
      print('Veri silme hatası: $e'); // Hata logu
    }
  }

  // ========== İSTATİSTİKLER ==========

  // Toplam günlük girişi sayısı
  Future<int> getTotalDiaryCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) FROM $tableDiary');
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      print('Günlük sayısı getirme hatası: $e');
      return 0;
    }
  }

  // Toplam not sayısı
  Future<int> getTotalNotesCount() async {
    try {
      final db = await database;
      final result = await db.rawQuery('SELECT COUNT(*) FROM $tableNotes');
      return Sqflite.firstIntValue(result) ?? 0;
    } catch (e) {
      print('Not sayısı getirme hatası: $e');
      return 0;
    }
  }

  // Tamamlanan/tamamlanmayan plan sayıları
  Future<Map<String, int>> getPlansStatistics() async {
    try {
      final db = await database;
      final completed = await db.rawQuery('SELECT COUNT(*) FROM $tablePlans WHERE is_completed = 1');
      final pending = await db.rawQuery('SELECT COUNT(*) FROM $tablePlans WHERE is_completed = 0');
      
      return {
        'completed': Sqflite.firstIntValue(completed) ?? 0,
        'pending': Sqflite.firstIntValue(pending) ?? 0,
      };
    } catch (e) {
      print('Plan istatistikleri getirme hatası: $e');
      return {'completed': 0, 'pending': 0};
    }
  }
}