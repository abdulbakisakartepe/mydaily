// Ana Ekran - Bottom Navigation ile ana sayfa
// Bu ekran uygulamanın ana navigasyon merkezi
// 4 ana sekme: Ana Sayfa, Günlük, Notlar, Planlar

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/diary_entry.dart';
import '../models/note.dart';
import '../models/plan.dart';

// Ekranlar
import 'diary_screen.dart';
import 'notes_screen.dart';
import 'plans_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  // Bottom navigation için seçili sayfa indeksi
  int _selectedIndex = 0;
  
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Sayfa controller
  final PageController _pageController = PageController();
  
  // Son veriler için cache
  List<DiaryEntry> _recentDiaryEntries = [];
  List<Note> _recentNotes = [];
  List<Plan> _recentPlans = [];
  
  // İstatistikler
  Map<String, int> _stats = {
    'totalDiary': 0,
    'totalNotes': 0,
    'completedPlans': 0,
    'pendingPlans': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadRecentData();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  // Son verileri yükle
  Future<void> _loadRecentData() async {
    try {
      // Son günlük girişleri (en fazla 3 tane)
      final allDiary = await _dbHelper.getAllDiaryEntries();
      _recentDiaryEntries = allDiary.take(3).toList();
      
      // Son notlar (en fazla 3 tane)
      final allNotes = await _dbHelper.getAllNotes();
      _recentNotes = allNotes.take(3).toList();
      
      // Son planlar (en fazla 3 tane)
      final allPlans = await _dbHelper.getAllPlans();
      _recentPlans = allPlans.take(3).toList();
      
      // İstatistikler
      final diaryCount = await _dbHelper.getTotalDiaryCount();
      final notesCount = await _dbHelper.getTotalNotesCount();
      final planStats = await _dbHelper.getPlansStatistics();
      
      setState(() {
        _stats = {
          'totalDiary': diaryCount,
          'totalNotes': notesCount,
          'completedPlans': planStats['completed'] ?? 0,
          'pendingPlans': planStats['pending'] ?? 0,
        };
      });
    } catch (e) {
      print('Veri yükleme hatası: $e');
    }
  }

  // Bottom navigation değiştiğinde
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  // Sayfa değiştiğinde
  void _onPageChanged(int index) {
    setState(() {
      _selectedIndex = index;
    });
    
    // Her sayfa değişiminde son verileri yenile
    if (index == 0) {
      _loadRecentData();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        controller: _pageController,
        onPageChanged: _onPageChanged,
        children: [
          _buildHomePage(),      // Ana Sayfa
          _buildDiaryPage(),     // Günlük
          _buildNotesPage(),     // Notlar
          _buildPlansPage(),     // Planlar
        ],
      ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              offset: const Offset(0, -2),
              blurRadius: 8,
            ),
          ],
        ),
        child: BottomNavigationBar(
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.white,
          selectedItemColor: AppTheme.primaryColor,
          unselectedItemColor: AppTheme.textSecondaryColor,
          selectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 12,
          ),
          unselectedLabelStyle: const TextStyle(
            fontWeight: FontWeight.w500,
            fontSize: 12,
          ),
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home_rounded),
              label: 'Ana Sayfa',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.book_rounded),
              label: 'Günlük',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.note_rounded),
              label: 'Notlar',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.calendar_today_rounded),
              label: 'Planlar',
            ),
          ],
        ),
      ),
    );
  }

  // Ana Sayfa İçeriği
  Widget _buildHomePage() {
    return RefreshIndicator(
      onRefresh: _loadRecentData,
      child: CustomScrollView(
        slivers: [
          // Ana Header
          SliverAppBar(
            expandedHeight: 180,
            floating: false,
            pinned: true,
            backgroundColor: Colors.transparent,
            elevation: 0,
            actions: [
              IconButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (context) => const SettingsScreen(),
                    ),
                  ).then((_) {
                    // Ayarlardan döndüğünde verileri yenile
                    _loadRecentData();
                  });
                },
                icon: const Icon(
                  Icons.settings_rounded,
                  color: Colors.white,
                ),
                tooltip: 'Ayarlar',
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: AppTheme.primaryGradientDecoration,
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          'My Daily',
                          style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getGreetingText(),
                          style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                            color: Colors.white.withOpacity(0.9),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(DateTime.now()),
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withOpacity(0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // Ana İçerik
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hızlı Eylemler
                  _buildQuickActions(),
                  
                  const SizedBox(height: 32),
                  
                  // İstatistikler
                  _buildStatistics(),
                  
                  const SizedBox(height: 32),
                  
                  // Son Aktiviteler
                  _buildRecentActivities(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Hızlı Eylemler
  Widget _buildQuickActions() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Hızlı Eylemler',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.book_rounded,
                title: 'Günlük Yaz',
                subtitle: 'Bugünü kaydet',
                color: AppTheme.primaryColor,
                onTap: () => _onItemTapped(1),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildActionCard(
                icon: Icons.note_add_rounded,
                title: 'Not Ekle',
                subtitle: 'Hızlı not al',
                color: AppTheme.accentColor,
                onTap: () => _onItemTapped(2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _buildActionCard(
                icon: Icons.calendar_today_rounded,
                title: 'Plan Yap',
                subtitle: 'Hedef belirle',
                color: AppTheme.secondaryColor,
                onTap: () => _onItemTapped(3),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: _buildActionCard(
                icon: Icons.search_rounded,
                title: 'Ara',
                subtitle: 'İçerik bul',
                color: AppTheme.warningColor,
                onTap: () {
                  // TODO: Arama sayfasına git
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Arama özelliği yakında!')),
                  );
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Eylem kartı
  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: AppTheme.cardShadow,
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: color,
                size: 28,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: AppTheme.textSecondaryColor,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  // İstatistikler
  Widget _buildStatistics() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'İstatistikler',
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: AppTheme.cardShadow,
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.book_rounded,
                      title: 'Günlük',
                      value: '${_stats['totalDiary']}',
                      color: AppTheme.primaryColor,
                    ),
                  ),
                  Container(
                    height: 40,
                    width: 1,
                    color: AppTheme.surfaceVariantColor,
                  ),
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.note_rounded,
                      title: 'Notlar',
                      value: '${_stats['totalNotes']}',
                      color: AppTheme.accentColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Container(
                height: 1,
                color: AppTheme.surfaceVariantColor,
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.check_circle_rounded,
                      title: 'Tamamlanan',
                      value: '${_stats['completedPlans']}',
                      color: AppTheme.successColor,
                    ),
                  ),
                  Container(
                    height: 40,
                    width: 1,
                    color: AppTheme.surfaceVariantColor,
                  ),
                  Expanded(
                    child: _buildStatItem(
                      icon: Icons.pending_rounded,
                      title: 'Bekleyen',
                      value: '${_stats['pendingPlans']}',
                      color: AppTheme.warningColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  // İstatistik item
  Widget _buildStatItem({
    required IconData icon,
    required String title,
    required String value,
    required Color color,
  }) {
    return Column(
      children: [
        Icon(
          icon,
          color: color,
          size: 28,
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          title,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
      ],
    );
  }

  // Son Aktiviteler
  Widget _buildRecentActivities() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Son Aktiviteler',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            TextButton(
              onPressed: () {
                // TODO: Tüm aktiviteleri göster
              },
              child: const Text('Tümünü Gör'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Son günlük girişleri
        if (_recentDiaryEntries.isNotEmpty) ...[
          Text(
            'Son Günlük Girişleri',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ..._recentDiaryEntries.map((entry) => _buildActivityItem(
            icon: Icons.book_rounded,
            title: entry.title,
            subtitle: DateFormat('d MMM yyyy', 'tr_TR').format(entry.createdDate),
            color: AppTheme.primaryColor,
            onTap: () => _onItemTapped(1),
          )),
          const SizedBox(height: 20),
        ],
        
        // Son notlar
        if (_recentNotes.isNotEmpty) ...[
          Text(
            'Son Notlar',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 12),
          ..._recentNotes.map((note) => _buildActivityItem(
            icon: Icons.note_rounded,
            title: note.title,
            subtitle: '${note.category} • ${DateFormat('d MMM yyyy', 'tr_TR').format(note.createdDate)}',
            color: AppTheme.accentColor,
            onTap: () => _onItemTapped(2),
          )),
          const SizedBox(height: 20),
        ],
      ],
    );
  }

  // Aktivite item
  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: color,
            size: 20,
          ),
        ),
        title: Text(
          title,
          style: Theme.of(context).textTheme.titleSmall,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        subtitle: Text(
          subtitle,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
        trailing: Icon(
          Icons.arrow_forward_ios_rounded,
          size: 16,
          color: AppTheme.textSecondaryColor,
        ),
        onTap: onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        tileColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      ),
    );
  }

  // Gerçek günlük sayfası
  Widget _buildDiaryPage() {
    return const DiaryScreen();
  }

  Widget _buildNotesPage() {
    return const NotesScreen();
  }

  Widget _buildPlansPage() {
    return const PlansScreen();
  }

  // Selamlama metni
  String _getGreetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) {
      return 'Günaydın! 🌅';
    } else if (hour < 17) {
      return 'İyi öğleden sonralar! ☀️';
    } else if (hour < 21) {
      return 'İyi akşamlar! 🌆';
    } else {
      return 'İyi geceler! 🌙';
    }
  }
}