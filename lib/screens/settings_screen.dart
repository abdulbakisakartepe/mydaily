// Ayarlar Ekranı
// Bu ekran uygulama ayarları ve kişiselleştirme seçeneklerini sunar
// Kullanıcı tercihlerini yönetir

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:provider/provider.dart';

// Tema
import '../themes/app_theme.dart';
import '../themes/theme_provider.dart';

// Veritabanı
import '../database/database_helper.dart';

// Main.dart'tan uygulama bilgileri
import '../main.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // Veritabanı helper
  final DatabaseHelper _dbHelper = DatabaseHelper();
  
  // Kullanıcı tercihleri (şimdilik hardcoded, gelecekte SharedPreferences kullanılabilir)
  String _userName = 'Kullanıcı';
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;
  String _selectedLanguage = 'Türkçe';
  
  // Loading durumu
  bool _isLoading = false;
  
  // İstatistikler
  Map<String, int> _appStats = {
    'totalDiary': 0,
    'totalNotes': 0,
    'completedPlans': 0,
    'pendingPlans': 0,
  };

  @override
  void initState() {
    super.initState();
    _loadAppStats();
  }

  // Uygulama istatistiklerini yükle
  Future<void> _loadAppStats() async {
    try {
      final diaryCount = await _dbHelper.getTotalDiaryCount();
      final notesCount = await _dbHelper.getTotalNotesCount();
      final planStats = await _dbHelper.getPlansStatistics();
      
      setState(() {
        _appStats = {
          'totalDiary': diaryCount,
          'totalNotes': notesCount,
          'completedPlans': planStats['completed'] ?? 0,
          'pendingPlans': planStats['pending'] ?? 0,
        };
      });
    } catch (e) {
      print('İstatistik yükleme hatası: $e');
    }
  }

  // Kullanıcı adını değiştir
  Future<void> _changeUserName() async {
    final TextEditingController controller = TextEditingController(text: _userName);
    
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Kullanıcı Adı Değiştir'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'Yeni kullanıcı adı',
            hintText: 'Adınızı girin',
          ),
          textCapitalization: TextCapitalization.words,
          maxLength: 50,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('İptal'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
            child: const Text('Kaydet'),
          ),
        ],
      ),
    );

    if (newName != null && newName.isNotEmpty) {
      setState(() {
        _userName = newName;
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kullanıcı adı güncellendi'),
          backgroundColor: AppTheme.successColor,
        ),
      );
    }
  }

  // Tüm verileri temizle
  Future<void> _clearAllData() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Tüm Verileri Temizle'),
        content: const Text(
          'Bu işlem tüm günlük girişlerinizi, notlarınızı ve planlarınızı kalıcı olarak silecek.\n\nBu işlem geri alınamaz. Devam etmek istediğinizden emin misiniz?'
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
            child: const Text('Tümünü Sil'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      setState(() {
        _isLoading = true;
      });

      try {
        await _dbHelper.clearAllData();
        await _loadAppStats();
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Tüm veriler temizlendi'),
              backgroundColor: AppTheme.successColor,
            ),
          );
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
  }

  // Uygulama hakkında dialog
  void _showAboutDialog() {
    showAboutDialog(
      context: context,
      applicationName: AppInfo.appName,
      applicationVersion: AppInfo.appVersion,
      applicationIcon: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppTheme.primaryColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(
          Icons.book_rounded,
          color: AppTheme.primaryColor,
          size: 32,
        ),
      ),
      children: [
        const SizedBox(height: 16),
        Text(
          AppInfo.appDescription,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 16),
        Text(
          'Özellikler:',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        ...AppInfo.features.map((feature) => Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text('• $feature'),
        )),
        const SizedBox(height: 16),
        Text(
          'Geliştirici: ${AppInfo.developerName}',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
      ],
    );
  }

  // Geri bildirim gönder
  void _sendFeedback() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Geri Bildirim'),
        content: const Text(
          'Geri bildirimlerinizi ${AppInfo.developerEmail} adresine gönderebilirsiniz.\n\nFikirleriniz ve önerileriniz bizim için çok değerli!'
        ),
        actions: [
          TextButton(
            onPressed: () {
              Clipboard.setData(const ClipboardData(text: AppInfo.developerEmail));
              Navigator.of(context).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('E-posta adresi panoya kopyalandı'),
                ),
              );
            },
            child: const Text('E-postayı Kopyala'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Tamam'),
          ),
        ],
      ),
    );
  }

  // Gizlilik politikasını aç
  Future<void> _launchPrivacyPolicy() async {
    final Uri url = Uri.parse('https://abdulbakisakartepe.github.io/mydaily-privacy/');
    
    try {
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw Exception('URL açılamadı: $url');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Tarayıcı açılırken hata oluştu: $e'),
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
            foregroundColor: Colors.white,
            elevation: 0,
            title: const Text(
              'Ayarlar',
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
                        const SizedBox(height: 40),
                        Text(
                          'Merhaba $_userName! 👋',
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 16,
                          ),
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
                  // Uygulama İstatistikleri
                  _buildStatsCard(),
                  
                  const SizedBox(height: 24),
                  
                  // Kişiselleştirme
                  _buildSectionTitle('Kişiselleştirme'),
                  const SizedBox(height: 16),
                  _buildPersonalizationSection(),
                  
                  const SizedBox(height: 32),
                  
                  // Uygulama Ayarları
                  // _buildSectionTitle('Uygulama'),
                  // const SizedBox(height: 16),
                  // _buildAppSection(),
                  
                  // const SizedBox(height: 32),
                  
                  // Veriler
                  _buildSectionTitle('Veriler'),
                  const SizedBox(height: 16),
                  _buildDataSection(),
                  
                  const SizedBox(height: 32),
                  
                  // Hakkında
                  _buildSectionTitle('Hakkında'),
                  const SizedBox(height: 16),
                  _buildAboutSection(),
                  
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Bölüm başlığı
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.bold,
        color: AppTheme.primaryColor,
      ),
    );
  }

  // İstatistik kartı
  Widget _buildStatsCard() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.analytics_rounded,
                  color: AppTheme.primaryColor,
                ),
                const SizedBox(width: 12),
                Text(
                  'Uygulama İstatistikleri',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 20),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Günlük',
                    '${_appStats['totalDiary']}',
                    Icons.book_rounded,
                    AppTheme.primaryColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Notlar',
                    '${_appStats['totalNotes']}',
                    Icons.note_rounded,
                    AppTheme.accentColor,
                  ),
                ),
              ],
            ),
            
            const SizedBox(height: 16),
            
            Row(
              children: [
                Expanded(
                  child: _buildStatItem(
                    'Tamamlanan',
                    '${_appStats['completedPlans']}',
                    Icons.check_circle_rounded,
                    AppTheme.successColor,
                  ),
                ),
                Expanded(
                  child: _buildStatItem(
                    'Bekleyen',
                    '${_appStats['pendingPlans']}',
                    Icons.pending_rounded,
                    AppTheme.warningColor,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // İstatistik item
  Widget _buildStatItem(String title, String value, IconData icon, Color color) {
    return Column(
      children: [
        Icon(icon, color: color, size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
            color: color,
          ),
        ),
        Text(
          title,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: AppTheme.textSecondaryColor,
          ),
        ),
      ],
    );
  }

  // Kişiselleştirme bölümü
  Widget _buildPersonalizationSection() {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.person_rounded, color: AppTheme.primaryColor),
            title: const Text('Kullanıcı Adı'),
            subtitle: Text(_userName),
            trailing: const Icon(Icons.edit_rounded),
            onTap: _changeUserName,
          ),
          // const Divider(height: 1),
          // SwitchListTile(
          //   secondary: const Icon(Icons.notifications_rounded, color: AppTheme.warningColor),
          //   title: const Text('Bildirimler'),
          //   subtitle: const Text('Hatırlatmalar ve güncellemeler'),
          //   value: _notificationsEnabled,
          //   onChanged: (value) {
          //     setState(() {
          //       _notificationsEnabled = value;
          //     });
          //   },
          //   activeColor: AppTheme.primaryColor,
          // ),
          const Divider(height: 1),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return SwitchListTile(
                secondary: const Icon(Icons.dark_mode_rounded, color: AppTheme.secondaryColor),
                title: const Text('Koyu Tema'),
                subtitle: Text(themeProvider.isDarkMode ? 'Aktif' : 'Kapalı'),
                value: themeProvider.isDarkMode,
                onChanged: (value) {
                  themeProvider.toggleTheme();
                },
                activeColor: AppTheme.primaryColor,
              );
            },
          ),
        ],
      ),
    );
  }

  // Uygulama bölümü
  // Widget _buildAppSection() {
  //   return Card(
  //     child: Column(
  //       children: [
  //         ListTile(
  //           leading: const Icon(Icons.language_rounded, color: AppTheme.accentColor),
  //           title: const Text('Dil'),
  //           subtitle: Text(_selectedLanguage),
  //           trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
  //           onTap: () {
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               const SnackBar(
  //                 content: Text('Çoklu dil desteği yakında gelecek!'),
  //               ),
  //             );
  //           },
  //         ),
  //         const Divider(height: 1),
  //         ListTile(
  //           leading: const Icon(Icons.feedback_rounded, color: AppTheme.successColor),
  //           title: const Text('Geri Bildirim Gönder'),
  //           subtitle: const Text('Fikirlerinizi bizimle paylaşın'),
  //           trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
  //           onTap: _sendFeedback,
  //         ),
  //         const Divider(height: 1),
  //         ListTile(
  //           leading: const Icon(Icons.star_rate_rounded, color: AppTheme.warningColor),
  //           title: const Text('Uygulamayı Değerlendir'),
  //           subtitle: const Text('Play Store\'da puan verin'),
  //           trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
  //           onTap: () {
  //             ScaffoldMessenger.of(context).showSnackBar(
  //               const SnackBar(
  //                 content: Text('Play Store entegrasyonu gelecek!'),
  //               ),
  //             );
  //           },
  //         ),
  //       ],
  //     ),
  //   );
  // }

  // Veriler bölümü
  Widget _buildDataSection() {
    return Card(
      child: Column(
        children: [
          // ListTile(
          //   leading: const Icon(Icons.backup_rounded, color: AppTheme.successColor),
          //   title: const Text('Veri Yedekleme'),
          //   subtitle: const Text('Verilerinizi yedekleyin'),
          //   trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          //   onTap: () {
          //     ScaffoldMessenger.of(context).showSnackBar(
          //       const SnackBar(
          //         content: Text('Yedekleme özelliği yakında gelecek!'),
          //       ),
          //     );
          //   },
          // ),
          // const Divider(height: 1),
          // ListTile(
          //   leading: const Icon(Icons.restore_rounded, color: AppTheme.accentColor),
          //   title: const Text('Veri Geri Yükleme'),
          //   subtitle: const Text('Yedekten geri yükleyin'),
          //   trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          //   onTap: () {
          //     ScaffoldMessenger.of(context).showSnackBar(
          //       const SnackBar(
          //         content: Text('Geri yükleme özelliği yakında gelecek!'),
          //       ),
          //     );
          //   },
          // ),
          // const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.delete_forever_rounded, color: AppTheme.errorColor),
            title: const Text('Tüm Verileri Temizle'),
            subtitle: const Text('Dikkat: Bu işlem geri alınamaz'),
            trailing: _isLoading 
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: _isLoading ? null : _clearAllData,
          ),
        ],
      ),
    );
  }

  // Hakkında bölümü
  Widget _buildAboutSection() {
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.info_rounded, color: AppTheme.primaryColor),
            title: const Text('Uygulama Hakkında'),
            subtitle: Text('Sürüm ${AppInfo.appVersion}'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: _showAboutDialog,
          ),
          const Divider(height: 1),
          ListTile(
            leading: const Icon(Icons.privacy_tip_rounded, color: AppTheme.secondaryColor),
            title: const Text('Gizlilik Politikası'),
            subtitle: const Text('Veri koruma ve gizlilik'),
            trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
            onTap: _launchPrivacyPolicy,
          ),
          // const Divider(height: 1),
          // ListTile(
          //   leading: const Icon(Icons.description_rounded, color: AppTheme.accentColor),
          //   title: const Text('Kullanım Koşulları'),
          //   subtitle: const Text('Hizmet şartları ve koşulları'),
          //   trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
          //   onTap: () {
          //     ScaffoldMessenger.of(context).showSnackBar(
          //       const SnackBar(
          //         content: Text('Kullanım koşulları sayfası yakında gelecek!'),
          //       ),
          //     );
          //   },
          // ),
        ],
      ),
    );
  }
}