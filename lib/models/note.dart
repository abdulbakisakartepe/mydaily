// Note Modeli - Notları temsil eden sınıf
// Bu sınıf, SQLite veritabanında notes tablosuna karşılık gelir

class Note {
  final int? id; // Otomatik artan birincil anahtar (null olabilir, veritabanı otomatik atar)
  final String title; // Notun başlığı
  final String content; // Notun içeriği
  final String category; // Not kategorisi (İş, Kişisel, Alışveriş vb.)
  final DateTime createdDate; // Oluşturulma tarihi
  final DateTime updatedDate; // Güncellenme tarihi

  // Constructor - Note nesnesi oluşturmak için
  Note({
    this.id, // id genellikle veritabanı tarafından otomatik atanır
    required this.title, // Başlık zorunlu
    required this.content, // İçerik zorunlu
    required this.category, // Kategori zorunlu
    required this.createdDate, // Oluşturulma tarihi zorunlu
    required this.updatedDate, // Güncellenme tarihi zorunlu
  });

  // Map'ten Note oluşturan factory constructor
  // SQLite'tan gelen veriyi Note nesnesine çevirmek için kullanılır
  factory Note.fromMap(Map<String, dynamic> map) {
    return Note(
      id: map['id']?.toInt(), // int'e çevir (null olabilir)
      title: map['title'] ?? '', // null ise boş string
      content: map['content'] ?? '', // null ise boş string
      category: map['category'] ?? 'Genel', // null ise 'Genel' kategorisi
      createdDate: DateTime.parse(map['created_date']), // String'den DateTime'a çevir
      updatedDate: DateTime.parse(map['updated_date']), // String'den DateTime'a çevir
    );
  }

  // Note'u Map'e çeviren method
  // SQLite'a veri kaydetmek için kullanılır
  Map<String, dynamic> toMap() {
    return {
      'id': id, // id varsa dahil et
      'title': title, // Başlık
      'content': content, // İçerik
      'category': category, // Kategori
      'created_date': createdDate.toIso8601String(), // DateTime'ı String'e çevir
      'updated_date': updatedDate.toIso8601String(), // DateTime'ı String'e çevir
    };
  }

  // Nesneyi kopyalama method'u (güncelleme işlemleri için)
  // Mevcut nesneyi değiştirmek yerine yeni bir nesne oluşturur (immutable pattern)
  Note copyWith({
    int? id,
    String? title,
    String? content,
    String? category,
    DateTime? createdDate,
    DateTime? updatedDate,
  }) {
    return Note(
      id: id ?? this.id, // Yeni değer varsa onu, yoksa mevcut değeri kullan
      title: title ?? this.title,
      content: content ?? this.content,
      category: category ?? this.category,
      createdDate: createdDate ?? this.createdDate,
      updatedDate: updatedDate ?? this.updatedDate,
    );
  }

  // Debug için güzel bir string representation
  @override
  String toString() {
    return 'Note(id: $id, title: $title, category: $category, createdDate: $createdDate)';
  }

  // İki Note nesnesini karşılaştırmak için
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Note &&
        other.id == id &&
        other.title == title &&
        other.content == content &&
        other.category == category &&
        other.createdDate == createdDate &&
        other.updatedDate == updatedDate;
  }

  // Hash code için (Set, Map kullanımında gerekli)
  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        content.hashCode ^
        category.hashCode ^
        createdDate.hashCode ^
        updatedDate.hashCode;
  }

  // Yaygın kullanılan kategori sabitleri
  // Kullanıcıların kolayca erişebilmesi için
  static const String categoryWork = 'İş';
  static const String categoryPersonal = 'Kişisel'; 
  static const String categoryShopping = 'Alışveriş';
  static const String categoryGeneral = 'Genel';
  static const String categoryIdeas = 'Fikirler';
  static const String categoryReminders = 'Hatırlatıcılar';

  // Tüm kategorileri listeleyen getter
  static List<String> get allCategories => [
    categoryGeneral,
    categoryWork,
    categoryPersonal,
    categoryShopping,
    categoryIdeas,
    categoryReminders,
  ];

  // Kategorinin renk kodunu döndüren method
  // UI'da farklı kategoriler için farklı renkler kullanmak için
  String get categoryColor {
    switch (category) {
      case categoryWork:
        return '#3B82F6'; // Mavi
      case categoryPersonal:
        return '#10B981'; // Yeşil
      case categoryShopping:
        return '#F59E0B'; // Turuncu
      case categoryIdeas:
        return '#8B5CF6'; // Mor
      case categoryReminders:
        return '#EF4444'; // Kırmızı
      default:
        return '#6B7280'; // Gri (Genel)
    }
  }

  // Kategorinin emoji'sini döndüren method
  // UI'da daha görsel bir sunum için
  String get categoryEmoji {
    switch (category) {
      case categoryWork:
        return '💼'; // İş çantası
      case categoryPersonal:
        return '👤'; // Kişi
      case categoryShopping:
        return '🛒'; // Alışveriş arabası
      case categoryIdeas:
        return '💡'; // Ampul
      case categoryReminders:
        return '⏰'; // Çalar saat
      default:
        return '📝'; // Not (Genel)
    }
  }
}