// Yeni Not Ekleme/Düzenleme Ekranı
// Bu ekran kullanıcının yeni not oluşturmasını veya mevcut notu düzenlemesini sağlar
// Kategori seçimi ve renk kodlaması ile organize edilmiş notlar

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/note.dart';

class AddNoteScreen extends StatefulWidget {
  // Var olan not düzenleme için (opsiyonel)
  final Note? note;
  
  const AddNoteScreen({super.key, this.note});

  @override
  State<AddNoteScreen> createState() => _AddNoteScreenState();
}

class _AddNoteScreenState extends State<AddNoteScreen> {
  // Form anahtarı
  final _formKey = GlobalKey<FormState>();
  
  // Text controller'ları
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Seçili kategori
  String _selectedCategory = Note.categoryGeneral;
  
  // Loading durumu
  bool _isLoading = false;
  
  // Düzenleme modu mu?
  bool get _isEditMode => widget.note != null;

  // Kategori renkleri
  final Map<String, Color> _categoryColors = {
    Note.categoryWork: Color(0xFF3B82F6),
    Note.categoryPersonal: Color(0xFF10B981),
    Note.categoryShopping: Color(0xFFF59E0B),
    Note.categoryIdeas: Color(0xFF8B5CF6),
    Note.categoryReminders: Color(0xFFEF4444),
    Note.categoryGeneral: Color(0xFF6B7280),
  };

  @override
  void initState() {
    super.initState();
    
    // Eğer düzenleme modundaysa mevcut değerleri doldur
    if (_isEditMode) {
      _titleController.text = widget.note!.title;
      _contentController.text = widget.note!.content;
      _selectedCategory = widget.note!.category;
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // Kategori rengi al
  Color _getCategoryColor(String category) {
    return _categoryColors[category] ?? AppTheme.textSecondaryColor;
  }

  // Kategori seçim modal'ını göster
  Future<void> _showCategoryPicker() async {
    final selectedCategory = await showModalBottomSheet<String>(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (BuildContext context) {
        return Container(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Handle bar
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              
              Text(
                'Kategori Seç',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Kategori listesi
              ...Note.allCategories.map((category) {
                final color = _getCategoryColor(category);
                final emoji = _getCategoryEmoji(category);
                
                return ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      emoji,
                      style: const TextStyle(fontSize: 20),
                    ),
                  ),
                  title: Text(category),
                  subtitle: Text(_getCategoryDescription(category)),
                  trailing: _selectedCategory == category
                      ? Icon(Icons.check_circle, color: color)
                      : null,
                  onTap: () {
                    Navigator.of(context).pop(category);
                  },
                );
              }).toList(),
              
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );

    if (selectedCategory != null) {
      setState(() {
        _selectedCategory = selectedCategory;
      });
    }
  }

  // Kategori emoji'si al
  String _getCategoryEmoji(String category) {
    switch (category) {
      case Note.categoryWork:
        return '💼';
      case Note.categoryPersonal:
        return '👤';
      case Note.categoryShopping:
        return '🛒';
      case Note.categoryIdeas:
        return '💡';
      case Note.categoryReminders:
        return '⏰';
      default:
        return '📝';
    }
  }

  // Kategori açıklaması al
  String _getCategoryDescription(String category) {
    switch (category) {
      case Note.categoryWork:
        return 'İş ile ilgili notlar';
      case Note.categoryPersonal:
        return 'Kişisel notlar ve düşünceler';
      case Note.categoryShopping:
        return 'Alışveriş listeleri';
      case Note.categoryIdeas:
        return 'Fikirler ve yaratıcı düşünceler';
      case Note.categoryReminders:
        return 'Hatırlatıcılar ve yapılacaklar';
      default:
        return 'Genel notlar';
    }
  }

  // Notu kaydet
  Future<void> _saveNote() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      
      if (_isEditMode) {
        // Mevcut notu güncelle
        final updatedNote = widget.note!.copyWith(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          category: _selectedCategory,
          updatedDate: now,
        );
        
        await _dbHelper.updateNote(updatedNote);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Not güncellendi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } else {
        // Yeni not oluştur
        final newNote = Note(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          category: _selectedCategory,
          createdDate: now,
          updatedDate: now,
        );
        
        await _dbHelper.insertNote(newNote);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Yeni not eklendi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      }
      
      // Geri dön ve başarı durumu gönder
      Navigator.of(context).pop(true);
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor = _getCategoryColor(_selectedCategory);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Notu Düzenle' : 'Yeni Not'),
        backgroundColor: categoryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Kaydet butonu
          TextButton(
            onPressed: _isLoading ? null : _saveNote,
            child: Text(
              'Kaydet',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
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
            // Kategori seçimi
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: categoryColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: categoryColor.withOpacity(0.3),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Kategori',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: categoryColor,
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  InkWell(
                    onTap: _showCategoryPicker,
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey[300]!),
                      ),
                      child: Row(
                        children: [
                          Text(
                            _getCategoryEmoji(_selectedCategory),
                            style: const TextStyle(fontSize: 24),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _selectedCategory,
                                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  _getCategoryDescription(_selectedCategory),
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.arrow_drop_down,
                            color: AppTheme.textSecondaryColor,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Başlık alanı
            TextFormField(
              controller: _titleController,
              decoration: InputDecoration(
                labelText: 'Başlık',
                hintText: 'Not başlığı',
                prefixIcon: Icon(Icons.title, color: categoryColor),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: categoryColor, width: 2),
                ),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Başlık gerekli';
                }
                if (value.trim().length < 2) {
                  return 'Başlık en az 2 karakter olmalı';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 20),
            
            // İçerik alanı
            TextFormField(
              controller: _contentController,
              decoration: InputDecoration(
                labelText: 'İçerik',
                hintText: 'Not içeriği...',
                prefixIcon: Icon(Icons.edit, color: categoryColor),
                alignLabelWithHint: true,
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide(color: categoryColor, width: 2),
                ),
              ),
              maxLines: 10,
              textInputAction: TextInputAction.newline,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'İçerik gerekli';
                }
                if (value.trim().length < 5) {
                  return 'İçerik en az 5 karakter olmalı';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 24),
            
            // Kaydetme butonu
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveNote,
                style: ElevatedButton.styleFrom(
                  backgroundColor: categoryColor,
                  foregroundColor: Colors.white,
                ),
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(_isEditMode ? 'Notu Güncelle' : 'Notu Kaydet'),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // İpuçları
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: categoryColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: categoryColor.withOpacity(0.2),
                  width: 1,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.lightbulb_outline,
                        color: categoryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'İpuçları',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: categoryColor,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    '• Açıklayıcı başlıklar kullanın\n'
                    '• Uygun kategori seçerek notlarınızı organize edin\n'
                    '• Önemli bilgileri vurgulayacak şekilde yazın\n'
                    '• Düzenli not alma alışkanlığı edinin',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: AppTheme.textSecondaryColor,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}