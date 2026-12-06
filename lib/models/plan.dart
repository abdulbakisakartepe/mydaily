// Plan Modeli - Planları temsil eden sınıf
// Bu sınıf, SQLite veritabanında plans tablosuna karşılık gelir
// Günlük, haftalık, aylık ve yıllık planları destekler

enum PlanType {
  daily,   // Günlük planlar
  weekly,  // Haftalık planlar
  monthly, // Aylık planlar
  yearly   // Yıllık planlar
}

class Plan {
  final int? id; // Otomatik artan birincil anahtar (null olabilir, veritabanı otomatik atar)
  final String title; // Planın başlığı
  final String description; // Planın açıklaması
  final PlanType planType; // Plan türü (günlük, haftalık, aylık, yıllık)
  final DateTime targetDate; // Hedef tarih
  final String? customStatusColor; // Kullanıcı tarafından seçilen özel durum rengi
  final bool isCompleted; // Tamamlandı mı?
  final DateTime createdDate; // Oluşturulma tarihi
  final DateTime updatedDate; // Güncellenme tarihi

  // Constructor - Plan nesnesi oluşturmak için
  Plan({
    this.id, // id genellikle veritabanı tarafından otomatik atanır
    required this.title, // Başlık zorunlu
    required this.description, // Açıklama zorunlu
    required this.planType, // Plan türü zorunlu
    required this.targetDate, // Hedef tarih zorunlu
    this.customStatusColor, // Özel durum rengi (opsiyonel)
    this.isCompleted = false, // Varsayılan olarak tamamlanmamış
    required this.createdDate, // Oluşturulma tarihi zorunlu
    required this.updatedDate, // Güncellenme tarihi zorunlu
  });

  // Map'ten Plan oluşturan factory constructor
  // SQLite'tan gelen veriyi Plan nesnesine çevirmek için kullanılır
  factory Plan.fromMap(Map<String, dynamic> map) {
    return Plan(
      id: map['id']?.toInt(), // int'e çevir (null olabilir)
      title: map['title'] ?? '', // null ise boş string
      description: map['description'] ?? '', // null ise boş string
      planType: _stringToPlanType(map['plan_type'] ?? 'daily'), // String'den enum'a çevir
      targetDate: DateTime.parse(map['target_date']), // String'den DateTime'a çevir
      customStatusColor: map['custom_status_color'], // Özel durum rengi
      isCompleted: (map['is_completed'] ?? 0) == 1, // SQLite'ta boolean 0/1 olarak saklanır
      createdDate: DateTime.parse(map['created_date']), // String'den DateTime'a çevir
      updatedDate: DateTime.parse(map['updated_date']), // String'den DateTime'a çevir
    );
  }

  // Plan'ı Map'e çeviren method
  // SQLite'a veri kaydetmek için kullanılır
  Map<String, dynamic> toMap() {
    return {
      'id': id, // id varsa dahil et
      'title': title, // Başlık
      'description': description, // Açıklama
      'plan_type': _planTypeToString(planType), // Enum'u String'e çevir
      'target_date': targetDate.toIso8601String(), // DateTime'ı String'e çevir
      'custom_status_color': customStatusColor, // Özel durum rengi
      'is_completed': isCompleted ? 1 : 0, // Boolean'ı 0/1'e çevir
      'created_date': createdDate.toIso8601String(), // DateTime'ı String'e çevir
      'updated_date': updatedDate.toIso8601String(), // DateTime'ı String'e çevir
    };
  }

  // Nesneyi kopyalama method'u (güncelleme işlemleri için)
  // Mevcut nesneyi değiştirmek yerine yeni bir nesne oluşturur (immutable pattern)
  Plan copyWith({
    int? id,
    String? title,
    String? description,
    PlanType? planType,
    DateTime? targetDate,
    String? customStatusColor,
    bool? isCompleted,
    DateTime? createdDate,
    DateTime? updatedDate,
  }) {
    return Plan(
      id: id ?? this.id, // Yeni değer varsa onu, yoksa mevcut değeri kullan
      title: title ?? this.title,
      description: description ?? this.description,
      planType: planType ?? this.planType,
      targetDate: targetDate ?? this.targetDate,
      customStatusColor: customStatusColor ?? this.customStatusColor,
      isCompleted: isCompleted ?? this.isCompleted,
      createdDate: createdDate ?? this.createdDate,
      updatedDate: updatedDate ?? this.updatedDate,
    );
  }

  // Plan türünü String'e çeviren helper method
  static String _planTypeToString(PlanType type) {
    switch (type) {
      case PlanType.daily:
        return 'daily';
      case PlanType.weekly:
        return 'weekly';
      case PlanType.monthly:
        return 'monthly';
      case PlanType.yearly:
        return 'yearly';
    }
  }

  // String'i PlanType'a çeviren helper method
  static PlanType _stringToPlanType(String typeString) {
    switch (typeString.toLowerCase()) {
      case 'daily':
        return PlanType.daily;
      case 'weekly':
        return PlanType.weekly;
      case 'monthly':
        return PlanType.monthly;
      case 'yearly':
        return PlanType.yearly;
      default:
        return PlanType.daily; // Varsayılan
    }
  }

  // Plan türünü Türkçe olarak döndüren getter
  String get planTypeDisplay {
    switch (planType) {
      case PlanType.daily:
        return 'Günlük';
      case PlanType.weekly:
        return 'Haftalık';
      case PlanType.monthly:
        return 'Aylık';
      case PlanType.yearly:
        return 'Yıllık';
    }
  }

  // Plan türünün emoji'sini döndüren getter
  String get planTypeEmoji {
    switch (planType) {
      case PlanType.daily:
        return '📅'; // Takvim
      case PlanType.weekly:
        return '📆'; // Haftalık takvim
      case PlanType.monthly:
        return '🗓️'; // Aylık takvim
      case PlanType.yearly:
        return '📊'; // Yıllık grafik
    }
  }

  // Plan türünün rengini döndüren getter
  String get planTypeColor {
    switch (planType) {
      case PlanType.daily:
        return '#3B82F6'; // Mavi
      case PlanType.weekly:
        return '#10B981'; // Yeşil
      case PlanType.monthly:
        return '#F59E0B'; // Turuncu
      case PlanType.yearly:
        return '#8B5CF6'; // Mor
    }
  }

  // Planın durumunu kontrol eden getter'lar
  bool get isOverdue {
    return !isCompleted && DateTime.now().isAfter(targetDate);
  }

  bool get isDueToday {
    final today = DateTime.now();
    return !isCompleted && 
           targetDate.year == today.year &&
           targetDate.month == today.month &&
           targetDate.day == today.day;
  }

  bool get isDueThisWeek {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    final weekEnd = weekStart.add(Duration(days: 6));
    return !isCompleted && 
           targetDate.isAfter(weekStart) && 
           targetDate.isBefore(weekEnd.add(Duration(days: 1)));
  }

  // Plan durumunun rengini döndüren getter
  String get statusColor {
    // Eğer özel renk seçilmişse onu kullan
    if (customStatusColor != null && !isCompleted && !isOverdue) {
      return customStatusColor!;
    }
    
    // Varsayılan durum renklerini kullan
    if (isCompleted) {
      return '#10B981'; // Yeşil - tamamlandı
    } else if (isOverdue) {
      return '#EF4444'; // Kırmızı - gecikmiş
    } else if (isDueToday) {
      return '#F59E0B'; // Turuncu - bugün bitiyor
    } else {
      return customStatusColor ?? '#6B7280'; // Özel renk varsa o, yoksa gri
    }
  }

  // Debug için güzel bir string representation
  @override
  String toString() {
    return 'Plan(id: $id, title: $title, planType: $planTypeDisplay, targetDate: $targetDate, isCompleted: $isCompleted)';
  }

  // İki Plan nesnesini karşılaştırmak için
  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is Plan &&
        other.id == id &&
        other.title == title &&
        other.description == description &&
        other.planType == planType &&
        other.targetDate == targetDate &&
        other.customStatusColor == customStatusColor &&
        other.isCompleted == isCompleted &&
        other.createdDate == createdDate &&
        other.updatedDate == updatedDate;
  }

  // Hash code için (Set, Map kullanımında gerekli)
  @override
  int get hashCode {
    return id.hashCode ^
        title.hashCode ^
        description.hashCode ^
        planType.hashCode ^
        targetDate.hashCode ^
        customStatusColor.hashCode ^
        isCompleted.hashCode ^
        createdDate.hashCode ^
        updatedDate.hashCode;
  }
}