// Notlar Ana Ekranı
// Bu ekran tüm notları listeler ve kategoriler halinde yönetir
// Arama, filtreleme ve yeni not ekleme işlevleri sağlar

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
import 'note_detail_screen.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> with TickerProviderStateMixin {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Notlar listesi
  List<Note> _notes = [];
  List<Note> _filteredNotes = [];
  
  // Arama controller
  final TextEditingController _searchController = TextEditingController();
  
  // Loading durumu
  bool _isLoading = true;
  
  // Seçili kategori
  String _selectedCategory = 'Tümü';
  
  // Kategori listesi
  List<String> _categories = ['Tümü'];
  
  // Tab controller
  late TabController _tabController;
  
  // Kategori renkleri
  final Map<String, Color> _categoryColors = {
    'Tümü': AppTheme.primaryColor,
    'İş': Color(0xFF3B82F6),
    'Kişisel': Color(0xFF10B981),
    'Alışveriş': Color(0xFFF59E0B),
    'Fikirler': Color(0xFF8B5CF6),
    'Hatırlatıcılar': Color(0xFFEF4444),
    'Genel': Color(0xFF6B7280),
  };

  @override
  void initState() {
    super.initState();
    _loadNotes();
    _searchController.addListener(_onSearchChanged);
    _tabController = TabController(length: 1, vsync: this); // Başlangıçta 1 tab
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // Notları yükle
  Future<void> _loadNotes() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final notes = await _dbHelper.getAllNotes();
      
      // Kategorileri çıkar
      Set<String> categorySet = {'Tümü'};
      for (var note in notes) {
        categorySet.add(note.category);
      }
      
      _categories = categorySet.toList();
      
      // Tab controller'ı yeniden oluştur
      _tabController.dispose();
      _tabController = TabController(length: _categories.length, vsync: this);
      
      setState(() {
        _notes = notes;
        _filteredNotes = notes;
        _isLoading = false;
      });
      
      _applyFilters();
    } catch (e) {
      print('Notları yükleme hatası: $e');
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
    List<Note> filtered = _notes;

    // Kategori filtresi
    if (_selectedCategory != 'Tümü') {
      filtered = filtered.where((note) => note.category == _selectedCategory).toList();
    }

    // Arama filtresi
    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((note) {
        return note.title.toLowerCase().contains(searchTerm) ||
               note.content.toLowerCase().contains(searchTerm) ||
               note.category.toLowerCase().contains(searchTerm);
      }).toList();
    }

    setState(() {
      _filteredNotes = filtered;
    });
  }

  // Kategori değiştir
  void _onCategoryChanged(int index) {
    setState(() {
      _selectedCategory = _categories[index];
    });
    _applyFilters();
  }

  // Yeni not ekleme ekranına git
  Future<void> _goToAddNote() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => const AddNoteScreen(),
      ),
    );

    // Eğer yeni not eklendiyse listeyi yenile
    if (result == true) {
      _loadNotes();
    }
  }

  // Not detay ekranına git
  Future<void> _goToNoteDetail(Note note) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => NoteDetailScreen(note: note),
      ),
    );

    // Eğer not güncellendiyse veya silindiyse listeyi yenile
    if (result == true) {
      _loadNotes();
    }
  }

  // Not sil
  Future<void> _deleteNote(Note note) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Not Sil'),
        content: Text('${note.title} başlıklı notu silmek istediğinizden emin misiniz?'),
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
        await _dbHelper.deleteNote(note.id!);
        _loadNotes();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Not silindi'),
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

  // Kategori rengi al
  Color _getCategoryColor(String category) {
    return _categoryColors[category] ?? AppTheme.textSecondaryColor;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return [
            // Ana AppBar
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: true,
              backgroundColor: AppTheme.primaryColor,
              elevation: 0,
              title: const Text(
                'Notlar',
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
                            '${_filteredNotes.length} Not',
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

            // Arama kutusu
            SliverToBoxAdapter(
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Notlarda ara...',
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
              ),
            ),

            // Kategori tabları
            if (_categories.length > 1)
              SliverPersistentHeader(
                pinned: true,
                delegate: _SliverAppBarDelegate(
                  TabBar(
                    controller: _tabController,
                    onTap: _onCategoryChanged,
                    isScrollable: true,
                    indicatorColor: AppTheme.primaryColor,
                    labelColor: AppTheme.primaryColor,
                    unselectedLabelColor: AppTheme.textSecondaryColor,
                    labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                    tabs: _categories.map((category) {
                      final color = _getCategoryColor(category);
                      return Tab(
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: color,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(category),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
          ];
        },
        
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _filteredNotes.isEmpty
                ? _buildEmptyState()
                : _buildNotesList(),
      ),
      
      // Yeni not ekleme butonu
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToAddNote,
        backgroundColor: AppTheme.primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Not'),
      ),
    );
  }

  // Boş durum widget'ı
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _searchController.text.isNotEmpty
                ? Icons.search_off
                : Icons.note_outlined,
            size: 80,
            color: AppTheme.textSecondaryColor.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isNotEmpty
                ? 'Arama kriterlerinize uygun not bulunamadı'
                : 'Henüz not yok',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _searchController.text.isNotEmpty
                ? 'Farklı arama terimleri deneyin'
                : 'İlk notunuzu oluşturmak için + butonuna basın',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondaryColor.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Notlar listesi
  Widget _buildNotesList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredNotes.length,
      itemBuilder: (context, index) {
        final note = _filteredNotes[index];
        return _buildNoteCard(note);
      },
    );
  }

  // Not kartı
  Widget _buildNoteCard(Note note) {
    final categoryColor = _getCategoryColor(note.category);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _goToNoteDetail(note),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık ve menü satırı
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        note.title,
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
                          _deleteNote(note);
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
                
                const SizedBox(height: 8),
                
                // Kategori ve tarih
                Row(
                  children: [
                    // Kategori chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: categoryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: categoryColor.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${note.categoryEmoji} ${note.category}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: categoryColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    
                    const Spacer(),
                    
                    // Tarih
                    Text(
                      DateFormat('d MMM yyyy', 'tr_TR').format(note.createdDate),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // İçerik önizlemesi
                Text(
                  note.content,
                  style: Theme.of(context).textTheme.bodyMedium,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 12),
                
                // Alt bilgiler
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    // Güncelleme tarihi
                    if (note.updatedDate.difference(note.createdDate).inMinutes > 1)
                      Text(
                        'Güncellendi: ${DateFormat('d MMM', 'tr_TR').format(note.updatedDate)}',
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

// Tab bar için persistent header delegate
class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._tabBar);

  final TabBar _tabBar;

  @override
  double get minExtent => _tabBar.preferredSize.height;

  @override
  double get maxExtent => _tabBar.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Colors.white,
      child: _tabBar,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}