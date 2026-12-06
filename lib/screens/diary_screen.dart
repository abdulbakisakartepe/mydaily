// Günlük Ana Ekranı
// Bu ekran tüm günlük girişlerini listeler ve yönetir
// Arama, filtreleme ve yeni günlük ekleme işlevleri sağlar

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
import 'diary_detail_screen.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Günlük girişleri listesi
  List<DiaryEntry> _diaryEntries = [];
  List<DiaryEntry> _filteredEntries = [];
  
  // Arama controller
  final TextEditingController _searchController = TextEditingController();
  
  // Loading durumu
  bool _isLoading = true;
  
  // Seçili tarih filtresi
  DateTime? _selectedDate;
  
  @override
  void initState() {
    super.initState();
    _loadDiaryEntries();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    super.dispose();
  }

  // Günlük girişlerini yükle
  Future<void> _loadDiaryEntries() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final entries = await _dbHelper.getAllDiaryEntries();
      setState(() {
        _diaryEntries = entries;
        _filteredEntries = entries;
        _isLoading = false;
      });
    } catch (e) {
      print('Günlük girişleri yükleme hatası: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Arama değiştiğinde
  void _onSearchChanged() {
    _applyFilters();
  }

  // Filtreleri uygula
  void _applyFilters() {
    List<DiaryEntry> filtered = _diaryEntries;

    // Arama filtresi
    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((entry) {
        return entry.title.toLowerCase().contains(searchTerm) ||
               entry.content.toLowerCase().contains(searchTerm);
      }).toList();
    }

    // Tarih filtresi
    if (_selectedDate != null) {
      filtered = filtered.where((entry) {
        final entryDate = DateTime(
          entry.createdDate.year,
          entry.createdDate.month,
          entry.createdDate.day,
        );
        final filterDate = DateTime(
          _selectedDate!.year,
          _selectedDate!.month,
          _selectedDate!.day,
        );
        return entryDate.isAtSameMomentAs(filterDate);
      }).toList();
    }

    setState(() {
      _filteredEntries = filtered;
    });
  }

  // Tarih seçici göster
  Future<void> _showDatePicker() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('tr', 'TR'),
    );

    if (date != null) {
      setState(() {
        _selectedDate = date;
      });
      _applyFilters();
    }
  }

  // Tarih filtresini temizle
  void _clearDateFilter() {
    setState(() {
      _selectedDate = null;
    });
    _applyFilters();
  }

  // Yeni günlük ekleme ekranına git
  Future<void> _goToAddDiary() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const AddDiaryScreen(),
      ),
    );

    // Eğer yeni günlük eklendiyse listeyi yenile
    if (result == true) {
      _loadDiaryEntries();
    }
  }

  // Günlük detay ekranına git
  Future<void> _goToDiaryDetail(DiaryEntry entry) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => DiaryDetailScreen(entry: entry),
      ),
    );

    // Eğer günlük güncellendiyse veya silindiyse listeyi yenile
    if (result == true) {
      _loadDiaryEntries();
    }
  }

  // Günlük girişi sil
  Future<void> _deleteDiaryEntry(DiaryEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Günlük Girişi Sil'),
        content: Text('${entry.title} başlıklı günlük girişini silmek istediğinizden emin misiniz?'),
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
        await _dbHelper.deleteDiaryEntry(entry.id!);
        _loadDiaryEntries();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Günlük girişi silindi'),
            backgroundColor: AppTheme.successColor,
          ),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Hata: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 120,
            floating: false,
            pinned: true,
            backgroundColor: AppTheme.primaryColor,
            elevation: 0,
            title: const Text(
              'Günlük',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            centerTitle: true,
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: AppTheme.primaryGradientDecoration,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const SizedBox(height: 40), // AppBar title için boşluk
                        Text(
                          '${_filteredEntries.length} Günlük Girişi',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // Arama ve Filtreler
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  // Arama kutusu
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Günlük girişlerinde ara...',
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _searchController.clear();
                              },
                            )
                          : null,
                    ),
                  ),
                  
                  const SizedBox(height: 12),
                  
                  // Filtreler
                  Row(
                    children: [
                      // Tarih filtresi
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _showDatePicker,
                          icon: const Icon(Icons.date_range),
                          label: Text(
                            _selectedDate != null
                                ? DateFormat('d MMM yyyy', 'tr_TR').format(_selectedDate!)
                                : 'Tarih Seç',
                          ),
                          style: OutlinedButton.styleFrom(
                            backgroundColor: _selectedDate != null 
                                ? AppTheme.primaryColor.withOpacity(0.1)
                                : null,
                          ),
                        ),
                      ),
                      
                      if (_selectedDate != null) ...[
                        const SizedBox(width: 8),
                        IconButton(
                          onPressed: _clearDateFilter,
                          icon: const Icon(Icons.clear),
                          color: AppTheme.errorColor,
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Günlük girişleri listesi
          if (_isLoading)
            const SliverFillRemaining(
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (_filteredEntries.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _searchController.text.isNotEmpty || _selectedDate != null
                          ? Icons.search_off
                          : Icons.book_outlined,
                      size: 80,
                      color: AppTheme.textSecondaryColor.withOpacity(0.5),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      _searchController.text.isNotEmpty || _selectedDate != null
                          ? 'Arama kriterlerinize uygun günlük bulunamadı'
                          : 'Henüz günlük girişi yok',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTheme.textSecondaryColor,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _searchController.text.isNotEmpty || _selectedDate != null
                          ? 'Farklı arama terimleri deneyin'
                          : 'İlk günlük girişinizi yazmak için + butonuna basın',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondaryColor.withOpacity(0.7),
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, index) {
                  final entry = _filteredEntries[index];
                  return _buildDiaryEntryCard(entry);
                },
                childCount: _filteredEntries.length,
              ),
            ),
          
          // Alt boşluk (FAB için)
          const SliverToBoxAdapter(
            child: SizedBox(height: 80),
          ),
        ],
      ),
      
      // Yeni günlük ekleme butonu
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToAddDiary,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Günlük'),
      ),
    );
  }

  // Günlük girişi kartı
  Widget _buildDiaryEntryCard(DiaryEntry entry) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _goToDiaryDetail(entry),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık ve tarih satırı
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        entry.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'delete') {
                          _deleteDiaryEntry(entry);
                        }
                      },
                      itemBuilder: (context) => [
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
                
                const SizedBox(height: 4),
                
                // Tarih
                Text(
                  DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(entry.createdDate),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondaryColor,
                  ),
                ),
                
                const SizedBox(height: 12),
                
                // İçerik önizlemesi
                Text(
                  entry.content,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                
                // Fotoğraf varsa gösterim
                if (entry.photoPath != null) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          image: DecorationImage(
                            image: FileImage(File(entry.photoPath!)),
                            fit: BoxFit.cover,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                Icons.photo,
                                size: 16,
                                color: AppTheme.primaryColor,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'Fotoğraf var',
                                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                  color: AppTheme.primaryColor,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                          Text(
                            'Detayı görüntülemek için dokunun',
                            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppTheme.textSecondaryColor,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
                
                const SizedBox(height: 12),
                
                // Alt bilgiler
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Güncelleme tarihi
                    if (entry.updatedDate.difference(entry.createdDate).inMinutes > 1)
                      Text(
                        'Güncellendi: ${DateFormat('d MMM', 'tr_TR').format(entry.updatedDate)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryColor,
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    
                    // Detay ikonu
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 16,
                      color: AppTheme.textSecondaryColor,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}