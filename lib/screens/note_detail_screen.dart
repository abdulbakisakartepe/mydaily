// Not Detay Ekranı
// Bu ekran seçili notun tam detayını gösterir
// Düzenleme, silme ve kategori bazlı renk kodlaması özellikleri sağlar

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/note.dart';

// Ekranlar
import 'add_note_screen.dart';

class NoteDetailScreen extends StatefulWidget {
  final Note note;

  const NoteDetailScreen({super.key, required this.note});

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Güncel not (güncellemeler için)
  late Note _currentNote;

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
    _currentNote = widget.note;
  }

  // Kategori rengi al
  Color _getCategoryColor(String category) {
    return _categoryColors[category] ?? AppTheme.textSecondaryColor;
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

  // Düzenleme ekranına git
  Future<void> _editNote() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AddNoteScreen(note: _currentNote),
      ),
    );

    if (result == true) {
      // Not güncellendiyse güncel veriyi yeniden yükle
      _refreshNote();
    }
  }

  // Güncel veriyi yeniden yükle
  Future<void> _refreshNote() async {
    try {
      final allNotes = await _dbHelper.getAllNotes();
      final updatedNote = allNotes.firstWhere(
        (note) => note.id == _currentNote.id,
        orElse: () => _currentNote,
      );
      
      setState(() {
        _currentNote = updatedNote;
      });
    } catch (e) {
      print('Not yenileme hatası: $e');
    }
  }

  // Not sil
  Future<void> _deleteNote() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Not Sil'),
        content: const Text(
          'Bu notu silmek istediğinizden emin misiniz? '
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
        await _dbHelper.deleteNote(_currentNote.id!);
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Not silindi'),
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

  // Paylaşma özelliği (gelecekte eklenebilir)
  void _shareNote() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Paylaşım özelliği yakında gelecek!'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final categoryColor = _getCategoryColor(_currentNote.category);
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar with category color
          SliverAppBar(
            expandedHeight: 180,
            floating: false,
            pinned: true,
            backgroundColor: categoryColor,
            foregroundColor: Colors.white,
            flexibleSpace: FlexibleSpaceBar(
              title: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _currentNote.title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      categoryColor,
                      categoryColor.withOpacity(0.8),
                    ],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 60), // AppBar title için boşluk
                        Row(
                          children: [
                            Text(
                              _getCategoryEmoji(_currentNote.category),
                              style: const TextStyle(fontSize: 32),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _currentNote.category,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('d MMMM yyyy, EEEE', 'tr_TR')
                                        .format(_currentNote.createdDate),
                                    style: TextStyle(
                                      color: Colors.white.withOpacity(0.8),
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            actions: [
              // Düzenleme menüsü
              PopupMenuButton<String>(
                onSelected: (value) {
                  switch (value) {
                    case 'edit':
                      _editNote();
                      break;
                    case 'share':
                      _shareNote();
                      break;
                    case 'delete':
                      _deleteNote();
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
                  // Tarih ve güncelleme bilgisi
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: categoryColor.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: categoryColor.withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.access_time,
                          color: categoryColor,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Oluşturuldu: ${DateFormat('d MMMM yyyy, HH:mm', 'tr_TR').format(_currentNote.createdDate)}',
                                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: categoryColor,
                                ),
                              ),
                              if (_currentNote.updatedDate
                                      .difference(_currentNote.createdDate)
                                      .inMinutes > 1)
                                Text(
                                  'Güncellendi: ${DateFormat('d MMMM yyyy, HH:mm', 'tr_TR').format(_currentNote.updatedDate)}',
                                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: AppTheme.textSecondaryColor,
                                  ),
                                ),
                            ],
                          ),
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
                              color: categoryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'İçerik',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: categoryColor,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // İçerik metni
                        SelectableText(
                          _currentNote.content,
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            height: 1.6,
                            color: AppTheme.textPrimaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Kategori detayları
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
                              Icons.category,
                              color: categoryColor,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Kategori Detayları',
                              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: categoryColor,
                              ),
                            ),
                          ],
                        ),
                        
                        const SizedBox(height: 16),
                        
                        // Kategori bilgileri
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: categoryColor.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _getCategoryEmoji(_currentNote.category),
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _currentNote.category,
                                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                                      fontWeight: FontWeight.bold,
                                      color: categoryColor,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    _getCategoryDescription(_currentNote.category),
                                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                      color: AppTheme.textSecondaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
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
                          value: '${_currentNote.content.length}',
                          color: categoryColor,
                        ),
                        Container(
                          height: 40,
                          width: 1,
                          color: Colors.grey[300],
                        ),
                        _buildStatItem(
                          icon: Icons.format_list_bulleted,
                          label: 'Kelime',
                          value: '${_currentNote.content.split(' ').where((word) => word.isNotEmpty).length}',
                          color: categoryColor,
                        ),
                        Container(
                          height: 40,
                          width: 1,
                          color: Colors.grey[300],
                        ),
                        _buildStatItem(
                          icon: Icons.schedule,
                          label: 'Okuma',
                          value: '${(_currentNote.content.split(' ').length / 200).ceil()} dk',
                          color: categoryColor,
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
        onPressed: _editNote,
        backgroundColor: categoryColor,
        foregroundColor: Colors.white,
        child: const Icon(Icons.edit),
      ),
    );
  }

  // Kategori açıklaması al
  String _getCategoryDescription(String category) {
    switch (category) {
      case Note.categoryWork:
        return 'İş ile ilgili notlar ve görevler';
      case Note.categoryPersonal:
        return 'Kişisel notlar ve düşünceler';
      case Note.categoryShopping:
        return 'Alışveriş listeleri ve hatırlatıcılar';
      case Note.categoryIdeas:
        return 'Yaratıcı fikirler ve projeler';
      case Note.categoryReminders:
        return 'Hatırlatıcılar ve yapılacaklar';
      default:
        return 'Genel amaçlı notlar';
    }
  }

  // İstatistik item'ı
  Widget _buildStatItem({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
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