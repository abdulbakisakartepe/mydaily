// DiaryEntry Modeli - Günlük girişlerini temsil eden sınıf
// Bu sınıf, SQLite veritabanında diary_entries tablosuna karşılık gelir

class DiaryEntry {
  final int? id; // Otomatik artan birincil anahtar (null olabilir, veritabanı otomatik atar)
  final String title; // Günlük girişinin başlığı
  final String content; // Günlük girişinin içeriği
  final String? photoPath; // Fotoğraf yolu (varsa)
  final DateTime createdDate; // Oluşturulma tarihi
  final DateTime updatedDate; // Güncellenme tarihi

  // Constructor - DiaryEntry nesnesi oluşturmak için
  DiaryEntry({
    this.id, // id genellikle veritabanı tarafından otomatik atanır
    required this.title, // Başlık zorunlu
    required this.content, // İçerik zorunlu
    this.photoPath, // Fotoğraf opsiyonel
    required this.createdDate, // Oluşturulma tarihi zorunlu
    required this.updatedDate, // Güncellenme tarihi zorunlu
  });

  // Map'ten DiaryEntry oluşturan factory constructor
  // SQLite'tan gelen veriyi DiaryEntry nesnesine çevirmek için kullanılır
  factory DiaryEntry.fromMap(Map<String, dynamic> map) {
    return DiaryEntry(
      id: map['id']?.toInt(), // int'e çevir (null olabilir)
      title: map['title'] ?? '', // null ise boş string
      content: map['content'] ?? '', // null ise boş string
      photoPath: map['photo_path'], // null kalabilir
      createdDate: DateTime.parse(map['created_date']), // String'den DateTime'a çevir
      updatedDate: DateTime.parse(map['updated_date']), // String'den DateTime'a çevir
    );
  }

  // DiaryEntry'yi Map'e çeviren method
  // SQLite'a veri kaydetmek için kullanılır
  Map<String, dynamic> toMap() {
    return {
      'id': id, // id varsa dahil et
      'title': title, // Başlık
      'content': content, // İçerik
      'photo_path': photoPath, // Fotoğraf yolu (null olabilir)
      'created_date': createdDate.toIso8601String(), // DateTime'ı String'e çevir
      'updated_date': updatedDate.toIso8601String(), // DateTime'ı String'e çevir
    };
  }

  // Nesneyi kopyalama method'u (güncelleme işlemleri için)
  // Mevcut nesneyi değiştirmek yerine yeni bir nesne oluşturur (immutable pattern)
  DiaryEntry copyWith({
    int? id,
    String? title,
    String? content,
    String? photoPath,
    DateTime? createdDate,
    DateTime? updatedDate,
  }) {
    return DiaryEntry(
      id: id ?? this.id, // Yeni değer varsa onu, yoksa mevcut değeri kullan
      title: title ?? this.title,
      content: content ?? this.content,
      photoPath: photoPath ?? this.photoPath,
      createdDate: createdDate ?? this.createdDate,
      updatedDate: updatedDate ?? this.updatedDate,
    );
  }

  // Debug için güzel bir string representation
  @override
  String toString() {
    return 'DiaryEntry(id: $id, title: $title, createdDate: $createdDate)';
  }

  // İki DiaryEntry nesnesini karşılaştırmak için
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is DiaryEntry &&
        other.id == id &&
        other.title == title &&
        other.content == content &&
        other.photoPath == photoPath &&
        other.createdDate == createdDate &&
        other.updatedDate == updatedDate;
  }

  // Hash code için (Set, Map kullanımında gerekli)
  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        content.hashCode ^
        photoPath.hashCode ^
        createdDate.hashCode ^
        updatedDate.hashCode;
  }
}