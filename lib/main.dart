// My Daily App - Ana Giriş Noktası
// Bu dosya uygulamanın başlangıç noktasıdır
// Provider'ları, tema sistemini ve ana navigasyon yapısını kurar

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

// Tema sistemi
import 'themes/app_theme.dart';
import 'themes/theme_provider.dart';

// Ana ekran
import 'screens/home_screen.dart';

// Veritabanı
import 'database/database_helper.dart';

void main() async {
  // Flutter binding'ini başlat
  WidgetsFlutterBinding.ensureInitialized();
  
  // Türkçe tarih formatı için lokalizasyonu başlat
  await initializeDateFormatting('tr_TR', null);
  
  // Veritabanını önceden başlat (opsiyonel optimizasyon)
  try {
    await DatabaseHelper().database;
    print('Veritabanı başarıyla başlatıldı!');
  } catch (e) {
    print('Veritabanı başlatma hatası: $e');
  }
  
  // Status bar stilini ayarla (Android/iOS için)
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent, // Şeffaf status bar
      statusBarIconBrightness: Brightness.light, // Açık iconlar
      statusBarBrightness: Brightness.dark, // iOS için
    ),
  );
  
  // Desteklenen yönelimi ayarla (sadece dikey)
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Uygulamayı başlat
  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const MyDailyApp(),
    ),
  );
}

class MyDailyApp extends StatelessWidget {
  const MyDailyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        return MaterialApp(
          // Uygulama başlığı
          title: 'My Daily - Günlük & Planlama',
          
          // Debug banner'ını gizle
          debugShowCheckedModeBanner: false,
          
          // Tema sistemi - özel temamızı kullan
          theme: AppTheme.lightTheme,
          
          // Koyu tema
          darkTheme: AppTheme.darkTheme,
          
          // Tema modu (Provider'dan al)
          themeMode: themeProvider.themeMode,
      
      // Ana sayfa
      home: const HomeScreen(),
      
      // Lokalizasyon ayarları
      locale: const Locale('tr', 'TR'), // Türkçe
      supportedLocales: const [
        Locale('tr', 'TR'), // Türkçe
        Locale('en', 'US'), // İngilizce (fallback)
      ],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      
      // Uygulama genelinde kullanılacak stil ayarları
      builder: (context, child) {
        return MediaQuery(
          // Font scale'i sınırla (çok büyük fontları önle)
          data: MediaQuery.of(context).copyWith(
            textScaleFactor: MediaQuery.of(context).textScaleFactor.clamp(0.8, 1.2),
          ),
          child: child!,
        );
      },
    );
  },
);
}
}

// Uygulama bilgileri ve sürüm detayları
class AppInfo {
  static const String appName = 'My Daily';
  static const String appVersion = '1.0.0';
  static const String appDescription = 'Günlük tutma, not alma ve planlama uygulaması';
  static const String developerName = 'vireloom';
  static const String developerEmail = 'vireloomai@gmail.com';
  
  // Uygulama özellikleri
  static const List<String> features = [
    '📖 Günlük yazma ve fotoğraf ekleme',
    '📝 Kategorize edilebilir not alma',
    '📅 Günlük, haftalık, aylık ve yıllık planlama',
    '🔍 Gelişmiş arama ve filtreleme',
    '🎨 Modern ve sade tasarım',
    '💾 Yerel veri saklama (SQLite)',
  ];
  
  // Renk paleti bilgileri
  static const Map<String, String> colorPalette = {
    'Primary': '#6366F1',
    'Secondary': '#8B5CF6', 
    'Accent': '#06B6D4',
    'Background': '#F8FAFC',
    'Card': '#FFFFFF',
    'Text Primary': '#1E293B',
    'Text Secondary': '#64748B',
  };
}
