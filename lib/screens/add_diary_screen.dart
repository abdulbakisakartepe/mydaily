// Yeni Günlük Girişi Ekleme Ekranı
// Bu ekran kullanıcının yeni günlük girişi oluşturmasını sağlar
// Metin içeriği ve fotoğraf ekleme özelliği vardır

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/diary_entry.dart';

class AddDiaryScreen extends StatefulWidget {
  // Var olan günlük girişi düzenleme için (opsiyonel)
  final DiaryEntry? entry;
  
  const AddDiaryScreen({super.key, this.entry});

  @override
  State<AddDiaryScreen> createState() => _AddDiaryScreenState();
}

class _AddDiaryScreenState extends State<AddDiaryScreen> {
  // Form anahtarı
  final _formKey = GlobalKey<FormState>();
  
  // Text controller'ları
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Seçili fotoğraf
  File? _selectedImage;
  
  // Image picker
  final ImagePicker _picker = ImagePicker();
  
  // Loading durumu
  bool _isLoading = false;
  
  // Düzenleme modu mu?
  bool get _isEditMode => widget.entry != null;

  @override
  void initState() {
    super.initState();
    
    // Eğer düzenleme modundaysa mevcut değerleri doldur
    if (_isEditMode) {
      _titleController.text = widget.entry!.title;
      _contentController.text = widget.entry!.content;
      
      // Mevcut fotoğraf varsa yükle
      if (widget.entry!.photoPath != null) {
        _selectedImage = File(widget.entry!.photoPath!);
      }
    } else {
      // Yeni girişse bugünün tarihini başlık olarak öner
      _titleController.text = DateFormat('d MMMM yyyy', 'tr_TR').format(DateTime.now());
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  // Fotoğraf seçme menüsünü göster
  Future<void> _showImagePickerMenu() async {
    await showModalBottomSheet<void>(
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
                'Fotoğraf Seç',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Kamera seçeneği
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.camera_alt,
                    color: AppTheme.primaryColor,
                  ),
                ),
                title: const Text('Kameradan Çek'),
                subtitle: const Text('Yeni bir fotoğraf çek'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromCamera();
                },
              ),
              
              // Galeri seçeneği
              ListTile(
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.accentColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(
                    Icons.photo_library,
                    color: AppTheme.accentColor,
                  ),
                ),
                title: const Text('Galeriden Seç'),
                subtitle: const Text('Mevcut fotoğraflarından seç'),
                onTap: () {
                  Navigator.pop(context);
                  _pickImageFromGallery();
                },
              ),
              
              // Fotoğraf varsa silme seçeneği
              if (_selectedImage != null)
                ListTile(
                  leading: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppTheme.errorColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.delete,
                      color: AppTheme.errorColor,
                    ),
                  ),
                  title: const Text('Fotoğrafı Kaldır'),
                  subtitle: const Text('Seçili fotoğrafı kaldır'),
                  onTap: () {
                    Navigator.pop(context);
                    _removeImage();
                  },
                ),
              
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  // Kameradan fotoğraf çek
  Future<void> _pickImageFromCamera() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        final savedImage = await _saveImageToAppDirectory(image);
        setState(() {
          _selectedImage = savedImage;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Kameradan fotoğraf çekme hatası: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  // Galeriden fotoğraf seç
  Future<void> _pickImageFromGallery() async {
    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (image != null) {
        final savedImage = await _saveImageToAppDirectory(image);
        setState(() {
          _selectedImage = savedImage;
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Galeriden fotoğraf seçme hatası: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  // Fotoğrafı uygulama dizinine kaydet
  Future<File> _saveImageToAppDirectory(XFile image) async {
    final Directory appDir = await getApplicationDocumentsDirectory();
    final String fileName = 'diary_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final String filePath = '${appDir.path}/images/$fileName';
    
    // Images dizinini oluştur
    final Directory imagesDir = Directory('${appDir.path}/images');
    if (!await imagesDir.exists()) {
      await imagesDir.create(recursive: true);
    }
    
    // Dosyayı kopyala
    final File imageFile = File(image.path);
    return await imageFile.copy(filePath);
  }

  // Fotoğrafı kaldır
  void _removeImage() {
    setState(() {
      _selectedImage = null;
    });
  }

  // Günlük girişini kaydet
  Future<void> _saveDiaryEntry() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final now = DateTime.now();
      
      if (_isEditMode) {
        // Mevcut girişi güncelle
        final updatedEntry = widget.entry!.copyWith(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          photoPath: _selectedImage?.path,
          updatedDate: now,
        );
        
        await _dbHelper.updateDiaryEntry(updatedEntry);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Günlük girişi güncellendi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } else {
        // Yeni giriş oluştur
        final newEntry = DiaryEntry(
          title: _titleController.text.trim(),
          content: _contentController.text.trim(),
          photoPath: _selectedImage?.path,
          createdDate: now,
          updatedDate: now,
        );
        
        await _dbHelper.insertDiaryEntry(newEntry);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Yeni günlük girişi eklendi'),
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
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Günlüğü Düzenle' : 'Yeni Günlük'),
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          // Kaydet butonu
          TextButton(
            onPressed: _isLoading ? null : _saveDiaryEntry,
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
            // Başlık alanı
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Başlık',
                hintText: 'Günlük girişi başlığı',
                prefixIcon: Icon(Icons.title),
              ),
              textInputAction: TextInputAction.next,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'Başlık gerekli';
                }
                if (value.trim().length < 3) {
                  return 'Başlık en az 3 karakter olmalı';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 20),
            
            // İçerik alanı
            TextFormField(
              controller: _contentController,
              decoration: const InputDecoration(
                labelText: 'İçerik',
                hintText: 'Bugün neler oldu? Nasıl hissettin?',
                prefixIcon: Icon(Icons.edit),
                alignLabelWithHint: true,
              ),
              maxLines: 8,
              textInputAction: TextInputAction.newline,
              validator: (value) {
                if (value == null || value.trim().isEmpty) {
                  return 'İçerik gerekli';
                }
                if (value.trim().length < 10) {
                  return 'İçerik en az 10 karakter olmalı';
                }
                return null;
              },
            ),
            
            const SizedBox(height: 24),
            
            // Fotoğraf bölümü
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey[300]!),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.photo_camera, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        'Fotoğraf',
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Fotoğraf gösterimi veya ekleme butonu
                  if (_selectedImage != null)
                    Column(
                      children: [
                        // Seçili fotoğraf
                        Container(
                          width: double.infinity,
                          height: 200,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            image: DecorationImage(
                              image: FileImage(_selectedImage!),
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Değiştirme butonu
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _showImagePickerMenu,
                                icon: const Icon(Icons.edit),
                                label: const Text('Değiştir'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            OutlinedButton.icon(
                              onPressed: _removeImage,
                              icon: const Icon(Icons.delete),
                              label: const Text('Kaldır'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppTheme.errorColor,
                                side: const BorderSide(color: AppTheme.errorColor),
                              ),
                            ),
                          ],
                        ),
                      ],
                    )
                  else
                    // Fotoğraf ekleme butonu
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        onPressed: _showImagePickerMenu,
                        icon: const Icon(Icons.add_photo_alternate),
                        label: const Text('Fotoğraf Ekle'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.all(16),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            
            const SizedBox(height: 24),
            
            // Kaydetme butonu
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _saveDiaryEntry,
                child: _isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        ),
                      )
                    : Text(_isEditMode ? 'Günlüğü Güncelle' : 'Günlüğü Kaydet'),
              ),
            ),
            
            const SizedBox(height: 20),
            
            // İpuçları
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppTheme.primaryColor.withOpacity(0.05),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: AppTheme.primaryColor.withOpacity(0.2),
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
                        color: AppTheme.primaryColor,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'İpuçları',
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryColor,
                        ),
                      ),
                    ],
                  ),
                  
                  const SizedBox(height: 8),
                  
                  Text(
                    '• Duygularınızı açık bir şekilde ifade edin\n'
                    '• Gününüzdeki önemli olayları kaydedin\n'
                    '• Fotoğraf ekleyerek anılarınızı görselleştirin\n'
                    '• Düzenli günlük tutma alışkanlığı edinin',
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