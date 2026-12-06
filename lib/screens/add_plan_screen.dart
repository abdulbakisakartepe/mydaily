// Plan Ekleme/Düzenleme Ekranı
// Bu ekran yeni plan oluşturma veya mevcut planı düzenleme işlemlerini yönetir
// Tüm plan türlerini (günlük, haftalık, aylık, yıllık) destekler

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/plan.dart';

class AddPlanScreen extends StatefulWidget {
  final Plan? plan; // Düzenleme modunda kullanılacak
  final PlanType? initialPlanType; // İlk plan türü seçimi

  const AddPlanScreen({
    super.key,
    this.plan,
    this.initialPlanType,
  });

  @override
  State<AddPlanScreen> createState() => _AddPlanScreenState();
}

class _AddPlanScreenState extends State<AddPlanScreen> {
  // Form key
  final _formKey = GlobalKey<FormState>();
  
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Text controller'lar
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  
  // Plan özellikleri
  PlanType _planType = PlanType.daily;
  DateTime _targetDate = DateTime.now();
  String _statusColor = '#3B82F6';
  bool _isCompleted = false;
  
  // Durum
  bool _isLoading = false;
  bool _isEditing = false;
  
  // Plan türü renkleri
  final Map<PlanType, Color> _planTypeColors = {
    PlanType.daily: Color(0xFF3B82F6),     // Mavi
    PlanType.weekly: Color(0xFF10B981),    // Yeşil
    PlanType.monthly: Color(0xFFF59E0B),   // Turuncu
    PlanType.yearly: Color(0xFF8B5CF6),    // Mor
  };

  // Durum renkleri
  final List<String> _statusColors = [
    '#3B82F6', // Mavi
    '#10B981', // Yeşil
    '#F59E0B', // Turuncu
    '#EF4444', // Kırmızı
    '#8B5CF6', // Mor
    '#EC4899', // Pembe
  ];

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  // Verileri başlat
  void _initializeData() {
    if (widget.plan != null) {
      // Düzenleme modu
      _isEditing = true;
      final plan = widget.plan!;
      
      _titleController.text = plan.title;
      _descriptionController.text = plan.description;
      _planType = plan.planType;
      _targetDate = plan.targetDate;
      _statusColor = plan.customStatusColor ?? plan.statusColor;
      _isCompleted = plan.isCompleted;
    } else {
      // Yeni plan modu
      if (widget.initialPlanType != null) {
        _planType = widget.initialPlanType!;
      }
      
      // Plan türüne göre varsayılan tarihi ayarla
      _setDefaultTargetDate();
    }
  }

  // Varsayılan hedef tarihi ayarla
  void _setDefaultTargetDate() {
    final now = DateTime.now();
    
    switch (_planType) {
      case PlanType.daily:
        _targetDate = DateTime(now.year, now.month, now.day + 1);
        break;
      case PlanType.weekly:
        _targetDate = DateTime(now.year, now.month, now.day + 7);
        break;
      case PlanType.monthly:
        _targetDate = DateTime(now.year, now.month + 1, now.day);
        break;
      case PlanType.yearly:
        _targetDate = DateTime(now.year + 1, now.month, now.day);
        break;
    }
  }

  // Plan türü değiştir
  void _onPlanTypeChanged(PlanType newPlanType) {
    setState(() {
      _planType = newPlanType;
      if (!_isEditing) {
        _setDefaultTargetDate();
      }
    });
  }

  // Tarih seçici göster
  Future<void> _selectTargetDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _targetDate,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 5)),
      locale: const Locale('tr', 'TR'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: _getPlanTypeColor(_planType),
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      setState(() {
        _targetDate = picked;
      });
    }
  }

  // Renk seçici göster
  void _showColorPicker() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Durum Rengi Seç'),
        content: SizedBox(
          width: double.maxFinite,
          child: GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
            ),
            itemCount: _statusColors.length,
            itemBuilder: (context, index) {
              final colorHex = _statusColors[index];
              final color = Color(int.parse(colorHex.substring(1, 7), radix: 16) + 0xFF000000);
              final isSelected = _statusColor == colorHex;
              
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _statusColor = colorHex;
                  });
                  Navigator.of(context).pop();
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: AppTheme.textPrimaryColor, width: 3)
                        : null,
                  ),
                  child: isSelected
                      ? const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 24,
                        )
                      : null,
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
        ],
      ),
    );
  }

  // Planı kaydet
  Future<void> _savePlan() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final plan = Plan(
        id: _isEditing ? widget.plan!.id : null,
        title: _titleController.text.trim(),
        description: _descriptionController.text.trim(),
        planType: _planType,
        targetDate: _targetDate,
        customStatusColor: _statusColor,
        isCompleted: _isCompleted,
        createdDate: _isEditing ? widget.plan!.createdDate : DateTime.now(),
        updatedDate: DateTime.now(),
      );

      if (_isEditing) {
        await _dbHelper.updatePlan(plan);
      } else {
        await _dbHelper.insertPlan(plan);
      }

      if (mounted) {
        Navigator.of(context).pop(true); // Başarılı kayıt
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Plan türü rengi al
  Color _getPlanTypeColor(PlanType planType) {
    return _planTypeColors[planType] ?? AppTheme.primaryColor;
  }

  // Plan türü gösterimi
  String _getPlanTypeDisplay(PlanType planType) {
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

  // Plan türü emoji'si
  String _getPlanTypeEmoji(PlanType planType) {
    switch (planType) {
      case PlanType.daily:
        return '📅';
      case PlanType.weekly:
        return '📆';
      case PlanType.monthly:
        return '🗓️';
      case PlanType.yearly:
        return '📊';
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentTypeColor = _getPlanTypeColor(_planType);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(
          _isEditing ? 'Plan Düzenle' : 'Yeni Plan',
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: currentTypeColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_isLoading)
            const Center(
              child: Padding(
                padding: EdgeInsets.all(16.0),
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ),
            )
          else
            TextButton(
              onPressed: _savePlan,
              child: const Text(
                'Kaydet',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
        ],
      ),
      
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Plan türü seçimi
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Plan Türü',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    GridView.count(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisCount: 2,
                      crossAxisSpacing: 8,
                      mainAxisSpacing: 8,
                      childAspectRatio: 2.5,
                      children: PlanType.values.map((type) {
                        final isSelected = _planType == type;
                        final typeColor = _getPlanTypeColor(type);
                        
                        return GestureDetector(
                          onTap: () => _onPlanTypeChanged(type),
                          child: Container(
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? typeColor.withOpacity(0.1)
                                  : Colors.grey.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isSelected
                                    ? typeColor
                                    : Colors.grey.withOpacity(0.3),
                                width: isSelected ? 2 : 1,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  _getPlanTypeEmoji(type),
                                  style: const TextStyle(fontSize: 18),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  _getPlanTypeDisplay(type),
                                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                    color: isSelected ? typeColor : AppTheme.textSecondaryColor,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Başlık
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  controller: _titleController,
                  decoration: InputDecoration(
                    labelText: 'Başlık *',
                    hintText: 'Plan başlığını girin',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: currentTypeColor, width: 2),
                    ),
                    prefixIcon: Icon(
                      Icons.title,
                      color: currentTypeColor,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Başlık boş olamaz';
                    }
                    if (value.trim().length < 3) {
                      return 'Başlık en az 3 karakter olmalı';
                    }
                    return null;
                  },
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.sentences,
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Açıklama
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: TextFormField(
                  controller: _descriptionController,
                  decoration: InputDecoration(
                    labelText: 'Açıklama',
                    hintText: 'Plan detaylarını açıklayın',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: currentTypeColor, width: 2),
                    ),
                    prefixIcon: Icon(
                      Icons.description,
                      color: currentTypeColor,
                    ),
                    alignLabelWithHint: true,
                  ),
                  maxLines: 4,
                  maxLength: 500,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (value) {
                    if (value != null && value.isNotEmpty && value.trim().length < 10) {
                      return 'Açıklama en az 10 karakter olmalı';
                    }
                    return null;
                  },
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Hedef tarih
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hedef Tarih *',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    InkWell(
                      onTap: _selectTargetDate,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.withOpacity(0.3)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.calendar_today,
                              color: currentTypeColor,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(
                                DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(_targetDate),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: AppTheme.textSecondaryColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 16),
            
            // Durum rengi
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Durum Rengi',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    
                    InkWell(
                      onTap: _showColorPicker,
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.withOpacity(0.3)),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: Color(int.parse(_statusColor.substring(1, 7), radix: 16) + 0xFF000000),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 12),
                            const Text('Renk seç'),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_ios,
                              size: 16,
                              color: AppTheme.textSecondaryColor,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            // Düzenleme modunda tamamlanma durumu
            if (_isEditing) ...[
              const SizedBox(height: 16),
              
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.check_circle,
                        color: currentTypeColor,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Plan Tamamlandı',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Switch(
                        value: _isCompleted,
                        onChanged: (value) {
                          setState(() {
                            _isCompleted = value;
                          });
                        },
                        activeColor: AppTheme.successColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
            
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}