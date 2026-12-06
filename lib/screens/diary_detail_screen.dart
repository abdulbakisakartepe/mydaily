// Günlük Detay Ekranı
// Bu ekran seçili günlük girişinin tam detayını gösterir
// Düzenleme, silme ve tam boyut fotoğraf görüntüleme özellikleri sağlar

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'dart:io';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/diary_entry.dart';

// Ekranlar
import 'add_diary_screen.dart';

class DiaryDetailScreen extends StatefulWidget {
  final DiaryEntry entry;

  const DiaryDetailScreen({super.key, required this.entry});

  @override
  State<DiaryDetailScreen> createState() => _DiaryDetailScreenState();
}

class _DiaryDetailScreenState extends State<DiaryDetailScreen> {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Güncel günlük girişi (güncellemeler için)
  late DiaryEntry _currentEntry;

  @override
  void initState() {
    super.initState();
    _currentEntry = widget.entry;
  }

  // Düzenleme ekranına git
  Future<void> _editDiaryEntry() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AddDiaryScreen(entry: _currentEntry),
      ),
    );

    if (result == true) {
      // Günlük güncellendiyse güncel veriyi yeniden yükle
      _refreshEntry();
    }
  }

  // Güncel veriyi yeniden yükle
  Future<void> _refreshEntry() async {
    try {
      final allEntries = await _dbHelper.getAllDiaryEntries();
      final updatedEntry = allEntries.firstWhere(
        (entry) => entry.id == _currentEntry.id,
        orElse: () => _currentEntry,
      );
      
      setState(() {
        _currentEntry = updatedEntry;
      });
    } catch (e) {
      print('Günlük yenileme hatası: $e');
    }
  }

  // Günlük girişi sil
  Future<void> _deleteDiaryEntry() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Günlük Girişi Sil'),
        content: const Text(
          'Bu günlük girişini silmek istediğinizden emin misiniz? '
          'Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            style: TextButton.styleFrom(
              foregroundColor: AppTheme.errorColor,
            ),
            child: const Text('Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _dbHelper.deleteDiaryEntry(_currentEntry.id!);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Günlük girişi silindi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
        
        // Geri dön ve güncellenme durumu gönder
        Navigator.of(context).pop(true);
        
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Silme hatası: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  // Tam boyut fotoğraf görüntüle
  void _showFullSizeImage() {
    if (_currentEntry.photoPath == null) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _FullScreenImageView(
          imagePath: _currentEntry.photoPath!,
          title: _currentEntry.title,
        ),
      ),
    );
  }

  // Paylaşma özelliği (gelecekte eklenebilir)
  void _shareEntry() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Paylaşım özelliği yakında gelecek!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with image background (if photo exists)
          SliverAppBar(
            expandedHeight: _currentEntry.photoPath != null ? 300 : 150,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.7),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _currentEntry.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              background: _currentEntry.photoPath != null
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        // Fotoğraf arka planı
                        Image.file(
                          File(_currentEntry.photoPath!),
                          fit: BoxFit.cover,
                        ),
                        
                        // Gradient overlay
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.transparent,
                                Colors.black.withOpacity(0.7),
                              ],
                            ),
                          ),
                        ),
                        
                        // Tam boyut görüntüleme butonu
                        Positioned(
                          bottom: 80,
                          right: 16,
                          child: FloatingActionButton.small(
                            onPressed: _showFullSizeImage,
                            backgroundColor: Colors.white.withOpacity(0.9),
                            foregroundColor: AppTheme.primaryColor,
                            child: const Icon(Icons.fullscreen),
                          ),
                        ),
                      ],
                    )
                  : Container(
                      decoration: AppTheme.primaryGradientDecoration,
                    ),
            ),
            actions: [
              // Düzenleme menüsü
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _editDiaryEntry();
                      break;
                    case 'share':
                      _shareEntry();
                      break;
                    case 'delete':
                      _deleteDiaryEntry();
                      break;
                  }
                },
                itemBuilder: (context) => [
                  const PopupMenuItem(
                    value: 'edit',
                    child: ListTile(
                      leading: Icon(Icons.edit),
                      title: Text('Düzenle'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'share',
                    child: ListTile(
                      leading: Icon(Icons.share),
                      title: Text('Paylaş'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: ListTile(
                      leading: Icon(Icons.delete, color: AppTheme.errorColor),
                      title: Text('Sil'),
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ],
              ),
            ],
          ),

          // İçerik
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Tarih bilgisi
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppTheme.primaryColor.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.calendar_today,
                          color: AppTheme.primaryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                DateFormat('d MMMM yyyy, EEEE', 'tr_TR')
                                    .format(_currentEntry.createdDate),
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                DateFormat('HH:mm', 'tr_TR')
                                    .format(_currentEntry.createdDate),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondaryColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        
                        // Güncelleme bilgisi
                        if (_currentEntry.updatedDate
                                .difference(_currentEntry.createdDate)
                                .inMinutes > 1)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                'Güncellendi',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondaryColor,
                                ),
                              ),
                              Text(
                                DateFormat('d MMM, HH:mm', 'tr_TR')
                                    .format(_currentEntry.updatedDate),
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.textSecondaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Ana içerik
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: AppTheme.cardShadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // İçerik başlığı
                        Row(
                          children: [
                            Icon(
                              Icons.article,
                              color: AppTheme.primaryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'İçerik',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // İçerik metni
                        Text(
                          _currentEntry.content,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            height: 1.6,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  // Fotoğraf bölümü (eğer fotoğraf küçükse veya yoksa)
                  if (_currentEntry.photoPath != null) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: AppTheme.cardShadow,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.photo,
                                color: AppTheme.primaryColor,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                'Fotoğraf',
                                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.primaryColor,
                                ),
                              ),
                              const Spacer(),
                              TextButton.icon(
                                onPressed: _showFullSizeImage,
                                icon: const Icon(Icons.fullscreen),
                                label: const Text('Tam Boyut'),
                              ),
                            ],
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Küçük fotoğraf önizlemesi
                          GestureDetector(
                            onTap: _showFullSizeImage,
                            child: Container(
                              width: double.infinity,
                              height: 200,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                image: DecorationImage(
                                  image: FileImage(File(_currentEntry.photoPath!)),
                                  fit: BoxFit.cover,
                                ),
                              ),
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  color: Colors.black.withOpacity(0.1),
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.zoom_in,
                                    color: Colors.white,
                                    size: 32,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  
                  const SizedBox(height: 24),
                  
                  // İstatistikler
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surfaceVariantColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem(
                          icon: Icons.text_fields,
                          label: 'Karakter',
                          value: '${_currentEntry.content.length}',
                        ),
                        Container(
                          height: 40,
                          width: 1,
                          color: Colors.grey[300],
                        ),
                        _buildStatItem(
                          icon: Icons.format_list_bulleted,
                          label: 'Kelime',
                          value: '${_currentEntry.content.split(' ').length}',
                        ),
                        Container(
                          height: 40,
                          width: 1,
                          color: Colors.grey[300],
                        ),
                        _buildStatItem(
                          icon: Icons.photo,
                          label: 'Fotoğraf',
                          value: _currentEntry.photoPath != null ? '1' : '0',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      
      // Düzenleme butonu
      floatingActionButton: FloatingActionButton(
        onPressed: _editDiaryEntry,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.edit),
      ),
    );
  }

  // İstatistik item'ı
  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: AppTheme.primaryColor,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryColor,
          ),
        ),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
      ],
    );
  }
}

// Tam ekran fotoğraf görüntüleme widget'ı
class _FullScreenImageView extends StatelessWidget {
  final String imagePath;
  final String title;

  const _FullScreenImageView({
    required this.imagePath,
    required this.title,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: const TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Center(
        child: InteractiveViewer(
          minScale: 0.5,
          maxScale: 3.0,
          child: Image.file(
            File(imagePath),
            fit: BoxFit.contain,
          ),
        ),
      ),
    );
  }
}