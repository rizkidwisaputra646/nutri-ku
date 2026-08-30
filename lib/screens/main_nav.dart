import 'package:flutter/material.dart';
import '../core/theme.dart'; // Pastikan AppColors.primary ada di sini
import 'home_screen.dart';
import 'scanner_screen.dart';
import 'history_screen.dart';
import 'insights_screen.dart';
import 'profile_screen.dart';

class MainNav extends StatefulWidget {
  const MainNav({super.key});

  @override
  State<MainNav> createState() => _MainNavState();
}

class _MainNavState extends State<MainNav> {
  int _currentIndex = 0;

  void _openScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const ScannerScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // 👇 Bikin area navbar transparan agar background aplikasi bisa "tembus"
      extendBody: true, 
      body: IndexedStack(
        index: _currentIndex,
        children: const [
          HomeScreen(),
          InsightsScreen(),
          HistoryScreen(),
          ProfileScreen(),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        elevation: 6, // Tambahan bayangan agar lebih pop-out
        onPressed: _openScanner,
        shape: const CircleBorder(),
        // Menggunakan icon scanner yang lebih modern
        child: const Icon(Icons.document_scanner_rounded, color: Colors.white, size: 28),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
      bottomNavigationBar: BottomAppBar(
        elevation: 10,
        shadowColor: Colors.black26,
        color: Colors.white,
        shape: const CircularNotchedRectangle(),
        notchMargin: 6.0, // 👇 Jarak lengkungan diperlebar agar tidak sesak
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          height: 70, // Tinggi navbar lebih lega
          child: Row(
            children: [
              _buildNavItem(Icons.home_rounded, 'Beranda', 0),
              _buildNavItem(Icons.bar_chart_rounded, 'Insights', 1),
              const SizedBox(width: 48), // Ruang khusus untuk FAB di tengah
              _buildNavItem(Icons.history_rounded, 'Riwayat', 2),
              _buildNavItem(Icons.person_rounded, 'Profil', 3),
            ],
          ),
        ),
      ),
    );
  }

  // 👇 Widget khusus untuk setiap tombol agar ada efek animasinya
  Widget _buildNavItem(IconData icon, String label, int index) {
    final isSelected = _currentIndex == index;
    
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _currentIndex = index),
        highlightColor: Colors.transparent, // Hilangkan efek klik default
        splashColor: Colors.transparent,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          mainAxisSize: MainAxisSize.min,
          children: [
            // Kotak sorotan (highlight) yang akan muncul dengan animasi
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              curve: Curves.easeOut,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primary.withOpacity(0.15) : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 26,
                color: isSelected ? AppColors.primary : Colors.grey.shade400,
              ),
            ),
            const SizedBox(height: 4),
            // Teks label
            Text(
              label,
              style: TextStyle(
                fontSize: 10,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                color: isSelected ? AppColors.primary : Colors.grey.shade500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}