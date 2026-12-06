// Planlar Ana Ekranı
// Bu ekran tüm planları listeler ve plan türlerine göre organizasyonu sağlar
// Günlük, haftalık, aylık ve yıllık plan türlerini destekler

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

// Tema
import '../themes/app_theme.dart';

// Veritabanı
import '../database/database_helper.dart';

// Modeller
import '../models/plan.dart';

// Ekranlar
import 'add_plan_screen.dart';
import 'plan_detail_screen.dart';

class PlansScreen extends StatefulWidget {
  const PlansScreen({super.key});

  @override
  State<PlansScreen> createState() => _PlansScreenState();
}

class _PlansScreenState extends State<PlansScreen> with TickerProviderStateMixin {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Planlar listesi
  List<Plan> _plans = [];
  List<Plan> _filteredPlans = [];
  
  // Arama controller
  final TextEditingController _searchController = TextEditingController();
  
  // Loading durumu
  bool _isLoading = true;
  
  // Seçili plan türü
  PlanType _selectedPlanType = PlanType.daily;
  
  // Durum filtresi (tümü, aktif, tamamlanan)
  String _statusFilter = 'Tümü';
  
  // Tab controller
  late TabController _tabController;
  
  // Plan türü renkleri
  final Map<PlanType, Color> _planTypeColors = {
    PlanType.daily: Color(0xFF3B82F6),     // Mavi
    PlanType.weekly: Color(0xFF10B981),    // Yeşil
    PlanType.monthly: Color(0xFFF59E0B),   // Turuncu
    PlanType.yearly: Color(0xFF8B5CF6),    // Mor
  };

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
    _loadPlans();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController.removeListener(_onSearchChanged);
    _searchController.dispose();
    _tabController.dispose();
    super.dispose();
  }

  // Planları yükle
  Future<void> _loadPlans() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final plans = await _dbHelper.getAllPlans();
      
      setState(() {
        _plans = plans;
        _isLoading = false;
      });
      
      _applyFilters();
    } catch (e) {
      print('Planları yükleme hatası: $e');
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
    List<Plan> filtered = _plans;

    // Plan türü filtresi
    filtered = filtered.where((plan) => plan.planType == _selectedPlanType).toList();

    // Durum filtresi
    switch (_statusFilter) {
      case 'Aktif':
        filtered = filtered.where((plan) => !plan.isCompleted).toList();
        break;
      case 'Tamamlanan':
        filtered = filtered.where((plan) => plan.isCompleted).toList();
        break;
      case 'Geciken':
        filtered = filtered.where((plan) => plan.isOverdue).toList();
        break;
      case 'Bugün':
        filtered = filtered.where((plan) => plan.isDueToday).toList();
        break;
    }

    // Arama filtresi
    if (_searchController.text.isNotEmpty) {
      final searchTerm = _searchController.text.toLowerCase();
      filtered = filtered.where((plan) {
        return plan.title.toLowerCase().contains(searchTerm) ||
               plan.description.toLowerCase().contains(searchTerm);
      }).toList();
    }

    // Sıralama (önce tamamlanmayanlar, sonra tarihe göre)
    filtered.sort((a, b) {
      if (a.isCompleted != b.isCompleted) {
        return a.isCompleted ? 1 : -1;
      }
      return a.targetDate.compareTo(b.targetDate);
    });

    setState(() {
      _filteredPlans = filtered;
    });
  }

  // Plan türü değiştir
  void _onPlanTypeChanged(int index) {
    final planTypes = [PlanType.daily, PlanType.weekly, PlanType.monthly, PlanType.yearly];
    setState(() {
      _selectedPlanType = planTypes[index];
    });
    _applyFilters();
  }

  // Durum filtresi değiştir
  void _onStatusFilterChanged(String filter) {
    setState(() {
      _statusFilter = filter;
    });
    _applyFilters();
  }

  // Yeni plan ekleme ekranına git
  Future<void> _goToAddPlan() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AddPlanScreen(initialPlanType: _selectedPlanType),
      ),
    );

    if (result == true) {
      _loadPlans();
    }
  }

  // Plan detay ekranına git
  Future<void> _goToPlanDetail(Plan plan) async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => PlanDetailScreen(plan: plan),
      ),
    );

    if (result == true) {
      _loadPlans();
    }
  }

  // Plan durumunu toggle et
  Future<void> _togglePlanCompletion(Plan plan) async {
    try {
      await _dbHelper.togglePlanCompletion(plan.id!);
      _loadPlans();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  // Plan sil
  Future<void> _deletePlan(Plan plan) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Plan Sil'),
        content: Text('${plan.title} başlıklı planı silmek istediğinizden emin misiniz?'),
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
        await _dbHelper.deletePlan(plan.id!);
        _loadPlans();
        
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Plan silindi'),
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

  // Plan türü rengi al
  Color _getPlanTypeColor(PlanType planType) {
    return _planTypeColors[planType] ?? AppTheme.primaryColor;
  }

  @override
  Widget build(BuildContext context) {
    final currentTypeColor = _getPlanTypeColor(_selectedPlanType);
    
    return Scaffold(
      body: NestedScrollView(
        headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
          return [
            // Ana AppBar
            SliverAppBar(
              expandedHeight: 120,
              floating: false,
              pinned: true,
              backgroundColor: currentTypeColor,
              elevation: 0,
              title: const Text(
                'Planlar',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
              centerTitle: true,
              flexibleSpace: FlexibleSpaceBar(
                background: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [currentTypeColor, currentTypeColor.withOpacity(0.8)],
                    ),
                  ),
                  child: SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.end,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 40),
                          Text(
                            '${_filteredPlans.length} Plan',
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

            // Arama ve filtreler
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
                        hintText: 'Planlarda ara...',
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
                    
                    // Durum filtreleri
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: ['Tümü', 'Aktif', 'Tamamlanan', 'Geciken', 'Bugün']
                            .map((filter) => Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: FilterChip(
                                label: Text(filter),
                                selected: _statusFilter == filter,
                                onSelected: (_) => _onStatusFilterChanged(filter),
                                selectedColor: currentTypeColor.withOpacity(0.2),
                                checkmarkColor: currentTypeColor,
                              ),
                            ))
                            .toList(),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Plan türü tabları
            SliverPersistentHeader(
              pinned: true,
              delegate: _SliverAppBarDelegate(
                TabBar(
                  controller: _tabController,
                  onTap: _onPlanTypeChanged,
                  indicatorColor: currentTypeColor,
                  labelColor: currentTypeColor,
                  unselectedLabelColor: AppTheme.textSecondaryColor,
                  labelStyle: const TextStyle(fontWeight: FontWeight.bold),
                  tabs: [
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_getPlanTypeColor(PlanType.daily) == currentTypeColor ? '📅' : '📅'),
                          const SizedBox(width: 4),
                          const Text('Günlük'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_getPlanTypeColor(PlanType.weekly) == currentTypeColor ? '📆' : '📆'),
                          const SizedBox(width: 4),
                          const Text('Haftalık'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_getPlanTypeColor(PlanType.monthly) == currentTypeColor ? '🗓️' : '🗓️'),
                          const SizedBox(width: 4),
                          const Text('Aylık'),
                        ],
                      ),
                    ),
                    Tab(
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(_getPlanTypeColor(PlanType.yearly) == currentTypeColor ? '📊' : '📊'),
                          const SizedBox(width: 4),
                          const Text('Yıllık'),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ];
        },
        
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _filteredPlans.isEmpty
                ? _buildEmptyState()
                : _buildPlansList(),
      ),
      
      // Yeni plan ekleme butonu
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _goToAddPlan,
        backgroundColor: currentTypeColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('Yeni Plan'),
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
                : Icons.calendar_today_outlined,
            size: 80,
            color: AppTheme.textSecondaryColor.withOpacity(0.5),
          ),
          const SizedBox(height: 16),
          Text(
            _searchController.text.isNotEmpty
                ? 'Arama kriterlerinize uygun plan bulunamadı'
                : 'Henüz ${_selectedPlanType.toString().split('.').last} plan yok',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondaryColor,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            _searchController.text.isNotEmpty
                ? 'Farklı arama terimleri deneyin'
                : 'İlk planınızı oluşturmak için + butonuna basın',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: AppTheme.textSecondaryColor.withOpacity(0.7),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Planlar listesi
  Widget _buildPlansList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _filteredPlans.length,
      itemBuilder: (context, index) {
        final plan = _filteredPlans[index];
        return _buildPlanCard(plan);
      },
    );
  }

  // Plan kartı
  Widget _buildPlanCard(Plan plan) {
    final planTypeColor = _getPlanTypeColor(plan.planType);
    final statusColor = Color(int.parse(plan.statusColor.substring(1, 7), radix: 16) + 0xFF000000);
    
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: plan.isCompleted ? 1 : 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          onTap: () => _goToPlanDetail(plan),
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Başlık ve tamamlama durumu
                Row(
                  children: [
                    // Tamamlama checkbox'ı
                    GestureDetector(
                      onTap: () => _togglePlanCompletion(plan),
                      child: Container(
                        padding: const EdgeInsets.all(2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: plan.isCompleted ? AppTheme.successColor : statusColor,
                            width: 2,
                          ),
                        ),
                        child: Icon(
                          plan.isCompleted ? Icons.check : Icons.circle_outlined,
                          color: plan.isCompleted ? AppTheme.successColor : Colors.transparent,
                          size: 20,
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: 12),
                    
                    Expanded(
                      child: Text(
                        plan.title,
                        style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.bold,
                          decoration: plan.isCompleted ? TextDecoration.lineThrough : null,
                          color: plan.isCompleted ? AppTheme.textSecondaryColor : null,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    
                    PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'delete') {
                          _deletePlan(plan);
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
                
                // Plan türü ve durum
                Row(
                  children: [
                    // Plan türü chip
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: planTypeColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: planTypeColor.withOpacity(0.3),
                          width: 1,
                        ),
                      ),
                      child: Text(
                        '${plan.planTypeEmoji} ${plan.planTypeDisplay}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: planTypeColor,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    
                    const SizedBox(width: 8),
                    
                    // Durum chip
                    if (plan.isOverdue && !plan.isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.errorColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.errorColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Gecikmiş',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.errorColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      )
                    else if (plan.isDueToday && !plan.isCompleted)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: AppTheme.warningColor.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppTheme.warningColor.withOpacity(0.3),
                            width: 1,
                          ),
                        ),
                        child: Text(
                          'Bugün',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppTheme.warningColor,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    
                    const Spacer(),
                    
                    // Hedef tarih
                    Text(
                      DateFormat('d MMM yyyy', 'tr_TR').format(plan.targetDate),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppTheme.textSecondaryColor,
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Açıklama
                Text(
                  plan.description,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: plan.isCompleted ? AppTheme.textSecondaryColor : null,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                
                const SizedBox(height: 12),
                
                // Alt bilgiler
                Row(
                  children: [
                    // Güncelleme tarihi
                    if (plan.updatedDate.difference(plan.createdDate).inMinutes > 1)
                      Text(
                        'Güncellendi: ${DateFormat('d MMM', 'tr_TR').format(plan.updatedDate)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppTheme.textSecondaryColor,
                        ),
                      )
                    else
                      const SizedBox.shrink(),
                    
                    const Spacer(),
                    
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