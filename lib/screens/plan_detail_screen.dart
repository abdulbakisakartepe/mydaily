// Plan Detay Ekranı
// Bu ekran seçilen planın detaylarını gösterir ve düzenleme imkanı sunar
// Plan bilgilerini görüntüler ve işlemler sunar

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

class PlanDetailScreen extends StatefulWidget {
  final Plan plan;

  const PlanDetailScreen({
    super.key,
    required this.plan,
  });

  @override
  State<PlanDetailScreen> createState() => _PlanDetailScreenState();
}

class _PlanDetailScreenState extends State<PlanDetailScreen> {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Güncel plan verisi
  late Plan _currentPlan;
  
  // Loading durumu
  bool _isLoading = false;
  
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
    _currentPlan = widget.plan;
  }

  // Plan türü rengi al
  Color _getPlanTypeColor(PlanType planType) {
    return _planTypeColors[planType] ?? AppTheme.primaryColor;
  }

  // Plan durumunu toggle et
  Future<void> _togglePlanCompletion() async {
    setState(() {
      _isLoading = true;
    });

    try {
      await _dbHelper.togglePlanCompletion(_currentPlan.id!);
      
      setState(() {
        _currentPlan = _currentPlan.copyWith(
          isCompleted: !_currentPlan.isCompleted,
          updatedDate: DateTime.now(),
        );
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _currentPlan.isCompleted ? 'Plan tamamlandı' : 'Plan aktif duruma getirildi'
          ),
          backgroundColor: _currentPlan.isCompleted ? AppTheme.successColor : AppTheme.primaryColor,
        ),
      );
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Hata: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  // Plan sil
  Future<void> _deletePlan() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Plan Sil'),
        content: Text(
          '${_currentPlan.title} başlıklı planı silmek istediğinizden emin misiniz?\n\nBu işlem geri alınamaz.'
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
      setState(() {
        _isLoading = true;
      });

      try {
        await _dbHelper.deletePlan(_currentPlan.id!);
        
        if (mounted) {
          Navigator.of(context).pop(true); // Geri dön ve güncelleme işareti gönder
          
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Plan silindi'),
              backgroundColor: AppTheme.successColor,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Hata: $e'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
        }
      }
    }
  }

  // Plan düzenle
  Future<void> _editPlan() async {
    final result = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => AddPlanScreen(plan: _currentPlan),
      ),
    );

    if (result == true) {
      // Güncellenmiş plan verisini yükle
      try {
        final plans = await _dbHelper.getAllPlans();
        final updatedPlan = plans.firstWhere((p) => p.id == _currentPlan.id);
        
        setState(() {
          _currentPlan = updatedPlan;
        });
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Plan güncelleme hatası: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  // Kalan süre hesapla
  String _getRemainingTime() {
    if (_currentPlan.isCompleted) {
      return 'Tamamlandı';
    }
    
    final now = DateTime.now();
    final difference = _currentPlan.targetDate.difference(now);
    
    if (difference.isNegative) {
      final overdueDays = difference.inDays.abs();
      if (overdueDays == 0) {
        return 'Bugün süresi doldu';
      } else if (overdueDays == 1) {
        return '1 gün gecikmiş';
      } else {
        return '$overdueDays gün gecikmiş';
      }
    } else if (difference.inDays == 0) {
      if (difference.inHours == 0) {
        return 'Bugün bitiyor';
      } else {
        return 'Bugün (${difference.inHours} saat)';
      }
    } else if (difference.inDays == 1) {
      return 'Yarın bitiyor';
    } else if (difference.inDays < 7) {
      return '${difference.inDays} gün kaldı';
    } else if (difference.inDays < 30) {
      final weeks = (difference.inDays / 7).floor();
      return '$weeks hafta kaldı';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months ay kaldı';
    } else {
      final years = (difference.inDays / 365).floor();
      return '$years yıl kaldı';
    }
  }

  // Kalan süre rengi
  Color _getRemainingTimeColor() {
    if (_currentPlan.isCompleted) {
      return AppTheme.successColor;
    } else if (_currentPlan.isOverdue) {
      return AppTheme.errorColor;
    } else if (_currentPlan.isDueToday) {
      return AppTheme.warningColor;
    } else {
      return AppTheme.textSecondaryColor;
    }
  }

  @override
  Widget build(BuildContext context) {
    final planTypeColor = _getPlanTypeColor(_currentPlan.planType);
    final statusColor = Color(int.parse(_currentPlan.statusColor.substring(1, 7), radix: 16) + 0xFF000000);
    
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          // App Bar
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: planTypeColor,
            foregroundColor: Colors.white,
            actions: [
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.all(16.0),
                  child: SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                    ),
                  ),
                )
              else
                PopupMenuButton<String>(
                  onSelected: (value) {
                    switch (value) {
                      case 'edit':
                        _editPlan();
                        break;
                      case 'delete':
                        _deletePlan();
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
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [planTypeColor, planTypeColor.withOpacity(0.8)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 80, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        // Plan türü ve durum
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.2),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${_currentPlan.planTypeEmoji} ${_currentPlan.planTypeDisplay}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (_currentPlan.isCompleted)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: AppTheme.successColor.withOpacity(0.9),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: const Text(
                                  '✓ Tamamlandı',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        
                        const SizedBox(height: 12),
                        
                        // Başlık
                        Text(
                          _currentPlan.title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          // İçerik
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Hızlı işlemler
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        children: [
                          // Tamamlama butonu
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              onPressed: _isLoading ? null : _togglePlanCompletion,
                              icon: Icon(
                                _currentPlan.isCompleted ? Icons.undo : Icons.check_circle,
                              ),
                              label: Text(
                                _currentPlan.isCompleted ? 'Aktif Duruma Getir' : 'Tamamlandı Olarak İşaretle'
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _currentPlan.isCompleted 
                                    ? AppTheme.warningColor 
                                    : AppTheme.successColor,
                                foregroundColor: Colors.white,
                                padding: const EdgeInsets.all(16),
                              ),
                            ),
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Düzenleme ve silme butonları
                          Row(
                            children: [
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isLoading ? null : _editPlan,
                                  icon: const Icon(Icons.edit),
                                  label: const Text('Düzenle'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: planTypeColor,
                                    side: BorderSide(color: planTypeColor),
                                    padding: const EdgeInsets.all(16),
                                  ),
                                ),
                              ),
                              
                              const SizedBox(width: 8),
                              
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: _isLoading ? null : _deletePlan,
                                  icon: const Icon(Icons.delete),
                                  label: const Text('Sil'),
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: AppTheme.errorColor,
                                    side: const BorderSide(color: AppTheme.errorColor),
                                    padding: const EdgeInsets.all(16),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Plan bilgileri
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Plan Bilgileri',
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          
                          const SizedBox(height: 16),
                          
                          // Hedef tarih
                          _buildInfoRow(
                            icon: Icons.calendar_today,
                            label: 'Hedef Tarih',
                            value: DateFormat('d MMMM yyyy, EEEE', 'tr_TR').format(_currentPlan.targetDate),
                            color: planTypeColor,
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Kalan süre
                          _buildInfoRow(
                            icon: Icons.timer,
                            label: 'Durum',
                            value: _getRemainingTime(),
                            color: _getRemainingTimeColor(),
                          ),
                          
                          const SizedBox(height: 12),
                          
                          // Oluşturulma tarihi
                          _buildInfoRow(
                            icon: Icons.add_circle_outline,
                            label: 'Oluşturuldu',
                            value: DateFormat('d MMM yyyy', 'tr_TR').format(_currentPlan.createdDate),
                            color: AppTheme.textSecondaryColor,
                          ),
                          
                          if (_currentPlan.updatedDate.difference(_currentPlan.createdDate).inMinutes > 1) ...[
                            const SizedBox(height: 12),
                            
                            // Güncellenme tarihi
                            _buildInfoRow(
                              icon: Icons.update,
                              label: 'Güncellendi',
                              value: DateFormat('d MMM yyyy, HH:mm', 'tr_TR').format(_currentPlan.updatedDate),
                              color: AppTheme.textSecondaryColor,
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 16),
                  
                  // Açıklama
                  if (_currentPlan.description.isNotEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Açıklama',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            
                            const SizedBox(height: 12),
                            
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: AppTheme.cardColor,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.grey.withOpacity(0.2),
                                  width: 1,
                                ),
                              ),
                              child: Text(
                                _currentPlan.description,
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  height: 1.5,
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
                            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          
                          const SizedBox(height: 12),
                          
                          Row(
                            children: [
                              Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: statusColor,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: Colors.grey.withOpacity(0.3),
                                    width: 1,
                                  ),
                                ),
                              ),
                              
                              const SizedBox(width: 12),
                              
                              Text(
                                _currentPlan.statusColor.toUpperCase(),
                                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  fontFamily: 'monospace',
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bilgi satırı widget'ı
  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
    required Color color,
  }) {
    return Row(
      children: [
        Icon(
          icon,
          color: color,
          size: 20,
        ),
        
        const SizedBox(width: 12),
        
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppTheme.textSecondaryColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
              
              Text(
                value,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}