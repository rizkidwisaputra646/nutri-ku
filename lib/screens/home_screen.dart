import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/auth_service.dart';
import '../services/food_log_service.dart';
import '../core/theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  // Fungsi untuk menampilkan pop-up edit target kalori & makro
  Future<void> _showEditTargetsDialog({
    required BuildContext context,
    required String uid,
    required int currentCalorie,
    required int currentProtein,
    required int currentCarbs,
    required int currentFat,
  }) async {
    final TextEditingController calorieController = TextEditingController(text: currentCalorie.toString());
    final TextEditingController proteinController = TextEditingController(text: currentProtein.toString());
    final TextEditingController carbsController = TextEditingController(text: currentCarbs.toString());
    final TextEditingController fatController = TextEditingController(text: currentFat.toString());

    return showDialog(
      context: context,
      builder: (context) {
        final textTheme = Theme.of(context).textTheme;
        return AlertDialog(
          title: Text(
            'Atur Target Nutrisi',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 8),
                _buildDialogField(calorieController, 'Target Kalori (kcal)', Icons.local_fire_department_rounded),
                _buildDialogField(proteinController, 'Target Protein (g)', Icons.fitness_center_rounded),
                _buildDialogField(carbsController, 'Target Karbohidrat (g)', Icons.cookie_outlined),
                _buildDialogField(fatController, 'Target Lemak (g)', Icons.opacity_rounded),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              onPressed: () async {
                final int? newCalorie = int.tryParse(calorieController.text);
                final int? newProtein = int.tryParse(proteinController.text);
                final int? newCarbs = int.tryParse(carbsController.text);
                final int? newFat = int.tryParse(fatController.text);

                if (newCalorie != null && newCalorie > 0 &&
                    newProtein != null && newProtein > 0 &&
                    newCarbs != null && newCarbs > 0 &&
                    newFat != null && newFat > 0) {
                  await FirebaseFirestore.instance.collection('users').doc(uid).update({
                    'dailyCalorieTarget': newCalorie,
                    'proteinTarget': newProtein,
                    'carbsTarget': newCarbs,
                    'fatTarget': newFat,
                  });
                  if (context.mounted) Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              child: const Text('Simpan', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDialogField(TextEditingController controller, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16.0),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        style: const TextStyle(color: AppColors.textDark),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(color: AppColors.textMuted),
          prefixIcon: Icon(icon, color: AppColors.textMuted, size: 20),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: Color(0xFFCBD5E1)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: const BorderSide(color: AppColors.primary, width: 2),
          ),
        ),
      ),
    );
  }

  String _formatFoodItems(List<dynamic> items) {
    if (items.isEmpty) return 'Makanan';
    final List<String> formatted = items.map((item) {
      final String rawName = item['name'] ?? '';
      if (rawName.isEmpty) return '';
      // Capitalize first letter of each item
      return rawName[0].toUpperCase() + rawName.substring(1).toLowerCase();
    }).where((name) => name.isNotEmpty).toList();
    return formatted.join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final User? currentUser = FirebaseAuth.instance.currentUser;
    final AuthService authService = AuthService();
    final textTheme = Theme.of(context).textTheme;

    if (currentUser == null) {
      return const Scaffold(body: Center(child: Text('Sesi telah berakhir.')));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Kalorin',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            letterSpacing: -0.5,
          ),
        ),
        centerTitle: false,
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: const Color(0xFFE2E8F0),
            height: 1.0,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: AppColors.textDark, size: 22),
            onPressed: () async {
              await authService.signOut();
            },
          )
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(currentUser.uid)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Menyiapkan profil Anda...'));
          }

          var userData = snapshot.data!.data() as Map<String, dynamic>;
          String name = userData['name'] ?? 'User';
          int dailyCalorieTarget = userData['dailyCalorieTarget'] ?? 2000;
          int proteinTarget = userData['proteinTarget'] ?? 150;
          int carbsTarget = userData['carbsTarget'] ?? 200;
          int fatTarget = userData['fatTarget'] ?? 60;

          final String todayStr = DateTime.now().toIso8601String().substring(0, 10);

          return StreamBuilder<QuerySnapshot>(
            stream: FoodLogService().getDailyLogsStream(currentUser.uid, todayStr),
            builder: (context, logSnapshot) {
              if (logSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              double consumedCalories = 0;
              double consumedProtein = 0;
              double consumedCarbs = 0;
              double consumedFat = 0;

              final dailyDocs = logSnapshot.data?.docs ?? [];
              for (var doc in dailyDocs) {
                var data = doc.data() as Map<String, dynamic>;
                consumedCalories += (data['totalCalories'] ?? 0).toDouble();
                consumedProtein += (data['totalProtein'] ?? 0).toDouble();
                consumedCarbs += (data['totalCarbs'] ?? 0).toDouble();
                consumedFat += (data['totalFat'] ?? 0).toDouble();
              }

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0, bottom: 120.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ─── Greeting Header ──────────────────────────
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Halo, $name 👋',
                                style: textTheme.headlineSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                  letterSpacing: -0.5,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _getCurrentDateStr(),
                                style: textTheme.bodySmall?.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          decoration: BoxDecoration(
                            gradient: AppColors.heroGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.local_fire_department_rounded, size: 16, color: Colors.white),
                              const SizedBox(width: 4),
                              Text(
                                'Jaga terus!',
                                style: textTheme.bodySmall?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ─── Calorie Summary ──────────────────────────────
                    _buildCalorieCard(
                      context: context,
                      uid: currentUser.uid,
                      target: dailyCalorieTarget,
                      consumed: consumedCalories,
                      proteinTarget: proteinTarget,
                      carbsTarget: carbsTarget,
                      fatTarget: fatTarget,
                    ),
                    const SizedBox(height: 20),

                    // ─── Macro Summary ────────────────────────────────
                    _buildMacrosCard(
                      context: context,
                      uid: currentUser.uid,
                      calorieTarget: dailyCalorieTarget,
                      proteinTarget: proteinTarget,
                      proteinConsumed: consumedProtein,
                      carbsTarget: carbsTarget,
                      carbsConsumed: consumedCarbs,
                      fatTarget: fatTarget,
                      fatConsumed: consumedFat,
                    ),
                    const SizedBox(height: 28),

                    // ─── Food Log Section ─────────────────────────────
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Makanan Hari Ini',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        if (dailyDocs.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
                            ),
                            child: Text(
                              '${dailyDocs.length} catatan',
                              style: textTheme.bodySmall?.copyWith(
                                color: AppColors.primary,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _buildDailyFoodList(context, dailyDocs),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // Get localized date string (Indonesian helper)
  String _getCurrentDateStr() {
    final DateTime now = DateTime.now();
    final List<String> months = [
      'Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni',
      'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'
    ];
    final List<String> days = [
      'Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'
    ];
    return "${days[now.weekday % 7]}, ${now.day} ${months[now.month - 1]}";
  }

  Widget _buildCalorieCard({
    required BuildContext context,
    required String uid,
    required int target,
    required double consumed,
    required int proteinTarget,
    required int carbsTarget,
    required int fatTarget,
  }) {
    final double progress = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final int remaining = (target - consumed).round();
    final bool isExceeded = remaining < 0;
    final textTheme = Theme.of(context).textTheme;

    return Container(
      decoration: BoxDecoration(
        gradient: isExceeded
            ? const LinearGradient(
                colors: [Color(0xFFFF5252), Color(0xFFD32F2F)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : AppColors.heroGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.30),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top row: label + edit button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kalori Hari Ini',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
              GestureDetector(
                onTap: () => _showEditTargetsDialog(
                  context: context,
                  uid: uid,
                  currentCalorie: target,
                  currentProtein: proteinTarget,
                  currentCarbs: carbsTarget,
                  currentFat: fatTarget,
                ),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.edit_rounded, size: 12, color: Colors.white),
                      const SizedBox(width: 4),
                      Text('Edit Target',
                        style: textTheme.bodySmall?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              // Circular Ring
              SizedBox(
                height: 90,
                width: 90,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      height: 80,
                      width: 80,
                      child: CircularProgressIndicator(
                        value: progress,
                        strokeWidth: 8,
                        backgroundColor: Colors.white.withValues(alpha: 0.25),
                        valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${(progress * 100).round()}%',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            fontSize: 16,
                            height: 1.1,
                          ),
                        ),
                        Text(
                          'terpenuhi',
                          style: textTheme.bodySmall?.copyWith(
                            fontSize: 9,
                            color: Colors.white.withValues(alpha: 0.8),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 20),
              // Stats column
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Consumed
                    Text(
                      '${consumed.round()} kcal',
                      style: textTheme.headlineMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        letterSpacing: -1,
                        height: 1,
                      ),
                    ),
                    Text(
                      'dikonsumsi',
                      style: textTheme.bodySmall?.copyWith(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Remaining / Exceeded pill
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isExceeded ? Icons.warning_rounded : Icons.local_fire_department_rounded,
                            size: 14, color: Colors.white,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            isExceeded
                                ? 'Lebih ${remaining.abs()} kcal'
                                : 'Sisa ${remaining.abs()} kcal',
                            style: textTheme.bodySmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Bottom: Target info bar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.flag_rounded, size: 13, color: Colors.white),
                const SizedBox(width: 5),
                Text(
                  'Target harian: $target kcal',
                  style: textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMacrosCard({
    required BuildContext context,
    required String uid,
    required int calorieTarget,
    required int proteinTarget,
    required double proteinConsumed,
    required int carbsTarget,
    required double carbsConsumed,
    required int fatTarget,
    required double fatConsumed,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Nutrisi Makro',
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 18, color: AppColors.primary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                onPressed: () => _showEditTargetsDialog(
                  context: context,
                  uid: uid,
                  currentCalorie: calorieTarget,
                  currentProtein: proteinTarget,
                  currentCarbs: carbsTarget,
                  currentFat: fatTarget,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildMacroBar(context, 'Protein', proteinConsumed, proteinTarget.toDouble(), AppColors.macroProtein),
          const SizedBox(height: 14),
          _buildMacroBar(context, 'Karbohidrat', carbsConsumed, carbsTarget.toDouble(), AppColors.macroCarbs),
          const SizedBox(height: 14),
          _buildMacroBar(context, 'Lemak', fatConsumed, fatTarget.toDouble(), AppColors.macroFat),
        ],
      ),
    );
  }

  Widget _buildMacroBar(BuildContext context, String label, double consumed, double target, Color barColor) {
    final double ratio = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final textTheme = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              label,
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            Text(
              '${consumed.toStringAsFixed(0)}g / ${target.toStringAsFixed(0)}g',
              style: textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(100),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 8,
            backgroundColor: const Color(0xFFF1F5F9),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
          ),
        ),
      ],
    );
  }

  Widget _buildDailyFoodList(BuildContext context, List<QueryDocumentSnapshot> docs) {
    final textTheme = Theme.of(context).textTheme;

    if (docs.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Column(
          children: [
            const Icon(Icons.restaurant_outlined, size: 40, color: Color(0xFFCBD5E1)),
            const SizedBox(height: 12),
            Text(
              'Belum ada makanan dicatat hari ini.',
              style: textTheme.bodyMedium?.copyWith(
                color: AppColors.textMuted,
                fontWeight: FontWeight.w500,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      );
    }

    // Single unified card for all logs, separated by thin dividers
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: ListView.separated(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: docs.length,
        separatorBuilder: (context, index) => const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
        itemBuilder: (context, index) {
          final doc = docs[index];
          final data = doc.data() as Map<String, dynamic>;
          final totalCalories = (data['totalCalories'] ?? 0).toDouble();
          final timestamp = data['timestamp'] as Timestamp?;
          final timeStr = timestamp != null 
              ? "${timestamp.toDate().hour.toString().padLeft(2, '0')}:${timestamp.toDate().minute.toString().padLeft(2, '0')}" 
              : "-";
          
          final items = data['items'] as List<dynamic>? ?? [];
          final String formattedName = _formatFoodItems(items);
          final String mealSlot = data['mealSlot'] ?? 'Makanan';

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                // Icon container
                Container(
                  width: 42,
                  height: 42,
                  decoration: const BoxDecoration(
                    color: Color(0xFFF0FDF4),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.restaurant_rounded, size: 20, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                // Food name + time
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              mealSlot,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              formattedName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: textTheme.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(Icons.schedule_rounded, size: 11, color: AppColors.textMuted),
                          const SizedBox(width: 3),
                          Text(
                            timeStr,
                            style: textTheme.bodySmall?.copyWith(
                              color: AppColors.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (items.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                              decoration: BoxDecoration(
                                color: const Color(0xFFF1F5F9),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: Text(
                                '${items.length} item',
                                style: textTheme.bodySmall?.copyWith(
                                  fontSize: 10,
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                // Calorie badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '+${totalCalories.toStringAsFixed(0)}',
                    style: textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}