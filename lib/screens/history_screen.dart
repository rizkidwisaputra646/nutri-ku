import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/food_log_service.dart';
import '../core/theme.dart';
import 'scanner_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final FoodLogService _foodLogService = FoodLogService();
  late DateTime _selectedDate;
  late DateTime _weekStartDate; // Hari Senin dari minggu yang sedang ditampilkan

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _selectedDate = DateTime(now.year, now.month, now.day);
    _weekStartDate = _getMondayOfWeek(_selectedDate);
  }

  DateTime _getMondayOfWeek(DateTime date) {
    // weekday: 1 = Senin, 7 = Minggu
    return date.subtract(Duration(days: date.weekday - 1));
  }

  void _previousWeek() {
    setState(() {
      _weekStartDate = _weekStartDate.subtract(const Duration(days: 7));
    });
  }

  void _nextWeek() {
    setState(() {
      _weekStartDate = _weekStartDate.add(const Duration(days: 7));
    });
  }

  void _goToToday() {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    setState(() {
      _selectedDate = today;
      _weekStartDate = _getMondayOfWeek(today);
    });
  }

  Future<void> _openDatePicker() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
              onSurface: AppColors.textDark,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      final normalized = DateTime(picked.year, picked.month, picked.day);
      setState(() {
        _selectedDate = normalized;
        _weekStartDate = _getMondayOfWeek(normalized);
      });
    }
  }

  String _formatDateKey(DateTime date) {
    return DateFormat('yyyy-MM-dd').format(date);
  }

  // Auto-detect default meal slot based on hour
  String _detectCurrentMealSlot() {
    final hour = DateTime.now().hour;
    if (hour >= 4 && hour < 11) return 'Sarapan';
    if (hour >= 11 && hour < 15) return 'Makan Siang';
    if (hour >= 15 && hour < 18) return 'Camilan';
    return 'Makan Malam';
  }

  // Modal Input Makanan Manual & Edit (Mendukung Backdated Logging)
  void _showManualEntryModal({
    DocumentSnapshot? editDoc,
  }) {
    final isEditing = editDoc != null;
    final editData = isEditing ? editDoc.data() as Map<String, dynamic> : null;

    final nameController = TextEditingController(
      text: isEditing ? (editData?['items']?[0]?['name'] ?? editData?['name'] ?? '') : '',
    );
    final calController = TextEditingController(
      text: isEditing ? ((editData?['totalCalories'] ?? 0).round().toString()) : '',
    );
    final proteinController = TextEditingController(
      text: isEditing ? ((editData?['totalProtein'] ?? 0).round().toString()) : '',
    );
    final carbsController = TextEditingController(
      text: isEditing ? ((editData?['totalCarbs'] ?? 0).round().toString()) : '',
    );
    final fatController = TextEditingController(
      text: isEditing ? ((editData?['totalFat'] ?? 0).round().toString()) : '',
    );

    String selectedSlot = isEditing ? (editData?['mealSlot'] ?? 'Makan Siang') : _detectCurrentMealSlot();
    final mealSlots = ['Sarapan', 'Makan Siang', 'Camilan', 'Makan Malam'];
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom + 20,
                left: 20,
                right: 20,
                top: 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          isEditing ? 'Edit Catatan Makanan' : 'Catat Makanan Manual',
                          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close_rounded, color: Colors.grey),
                          onPressed: () => Navigator.pop(ctx),
                        ),
                      ],
                    ),
                    // Tanggal Target Logging (Backdated Indicator)
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.calendar_today_rounded, size: 12, color: AppColors.primary),
                          const SizedBox(width: 6),
                          Text(
                            'Untuk Tanggal: ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate)}',
                            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                          ),
                        ],
                      ),
                    ),

                    // Nama Makanan
                    const Text('Nama Makanan / Minuman', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: nameController,
                      decoration: InputDecoration(
                        hintText: 'Contoh: Nasi Padang Rendang, Kopi Susu',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Pilihan Sesi Makan
                    const Text('Waktu / Sesi Makan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: mealSlots.map((slot) {
                          final isSelected = selectedSlot == slot;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8.0),
                            child: ChoiceChip(
                              label: Text(slot),
                              selected: isSelected,
                              selectedColor: AppColors.primary,
                              labelStyle: TextStyle(
                                color: isSelected ? Colors.white : AppColors.textDark,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                              onSelected: (_) => setModalState(() => selectedSlot = slot),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Kalori
                    const Text('Estimasi Kalori (kcal) *', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 6),
                    TextField(
                      controller: calController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: 'Contoh: 450',
                        suffixText: 'kcal',
                        filled: true,
                        fillColor: AppColors.background,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 16),

                    // Makronutrisi Opsional
                    const Text('Makronutrisi (Opsional)', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(child: _buildMiniMacroField(proteinController, 'Protein (g)', Colors.blue.shade700)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildMiniMacroField(carbsController, 'Karbo (g)', Colors.amber.shade800)),
                        const SizedBox(width: 8),
                        Expanded(child: _buildMiniMacroField(fatController, 'Lemak (g)', Colors.red.shade600)),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // Tombol Simpan
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: () async {
                          final name = nameController.text.trim();
                          final cal = double.tryParse(calController.text);

                          if (name.isEmpty || cal == null || cal <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Mohon masukkan nama makanan dan jumlah kalori yang valid')),
                            );
                            return;
                          }

                          final prot = double.tryParse(proteinController.text);
                          final carbs = double.tryParse(carbsController.text);
                          final fat = double.tryParse(fatController.text);

                          if (isEditing) {
                            await _foodLogService.updateFoodLog(
                              userId: user.uid,
                              logId: editDoc.id,
                              foodName: name,
                              mealSlot: selectedSlot,
                              calories: cal,
                              protein: prot ?? (cal * 0.25 / 4),
                              carbs: carbs ?? (cal * 0.50 / 4),
                              fat: fat ?? (cal * 0.25 / 9),
                            );
                          } else {
                            await _foodLogService.saveManualFoodLog(
                              userId: user.uid,
                              foodName: name,
                              mealSlot: selectedSlot,
                              calories: cal,
                              protein: prot,
                              carbs: carbs,
                              fat: fat,
                              targetDate: _formatDateKey(_selectedDate),
                            );
                          }

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(isEditing ? 'Catatan berhasil diperbarui' : 'Makanan berhasil dicatat!'),
                                backgroundColor: AppColors.primary,
                                behavior: SnackBarBehavior.floating,
                                margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
                              ),
                            );
                          }
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                          elevation: 0,
                        ),
                        child: Text(
                          isEditing ? 'Simpan Perubahan' : 'Catat ke Riwayat',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildMiniMacroField(TextEditingController controller, String label, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        const SizedBox(height: 4),
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: '0',
            filled: true,
            fillColor: AppColors.background,
            contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(10), borderSide: BorderSide.none),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmDelete(BuildContext context, String logId, String userId) async {
    return showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Catatan', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text('Apakah Anda yakin ingin menghapus catatan makanan ini dari riwayat?'),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                elevation: 0,
              ),
              onPressed: () async {
                await _foodLogService.deleteFoodLog(userId, logId);
                if (context.mounted) {
                  Navigator.pop(context);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Catatan makanan berhasil dihapus'),
                      backgroundColor: Colors.redAccent,
                      behavior: SnackBarBehavior.floating,
                      margin: EdgeInsets.only(bottom: 24, left: 16, right: 16),
                    ),
                  );
                }
              },
              child: const Text('Hapus', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Scaffold(body: Center(child: Text("Sesi telah berakhir.")));
    }

    final String selectedDateKey = _formatDateKey(_selectedDate);
    final now = DateTime.now();
    final bool isToday = _selectedDate.year == now.year &&
        _selectedDate.month == now.month &&
        _selectedDate.day == now.day;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Riwayat Makanan',
              style: textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
                letterSpacing: -0.5,
              ),
            ),
            Text(
              'Pantau perjalanan nutrisimu',
              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
            ),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (!isToday)
            Padding(
              padding: const EdgeInsets.only(right: 4.0),
              child: TextButton.icon(
                onPressed: _goToToday,
                icon: const Icon(Icons.today_rounded, size: 16, color: AppColors.primary),
                label: const Text('Hari Ini', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.calendar_month_rounded, color: AppColors.textDark),
            tooltip: 'Pilih Tanggal',
            onPressed: _openDatePicker,
          ),
          IconButton(
            icon: const Icon(Icons.add_circle_outline_rounded, color: AppColors.primary, size: 26),
            tooltip: 'Tambah Manual',
            onPressed: () => _showManualEntryModal(),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFFE2E8F0), height: 1.0),
        ),
      ),
      body: StreamBuilder<Set<String>>(
        stream: _foodLogService.getLoggedDatesStream(user.uid),
        builder: (context, datesSnapshot) {
          final loggedDates = datesSnapshot.data ?? {};

          return StreamBuilder<DocumentSnapshot>(
            stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
            builder: (context, userSnapshot) {
              final userData = userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
              final int dailyCalTarget = userData['dailyCalorieTarget'] ?? 2000;

              return Column(
                children: [
                  // 1. Horizontal Weekly Calendar Strip
                  _buildWeeklyCalendarStrip(loggedDates),

                  // 2. Data Makanan & Ringkasan Nutrisi Harian
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _foodLogService.getDailyLogsStream(user.uid, selectedDateKey),
                      builder: (context, logSnapshot) {
                        if (logSnapshot.connectionState == ConnectionState.waiting) {
                          return const Center(child: CircularProgressIndicator(color: AppColors.primary));
                        }

                        final docs = logSnapshot.data?.docs ?? [];

                        double totalCalories = 0;
                        double totalProtein = 0;
                        double totalCarbs = 0;
                        double totalFat = 0;

                        // Pengelompokan 4 Sesi Makan
                        final Map<String, List<DocumentSnapshot>> groupedMeals = {
                          'Sarapan': [],
                          'Makan Siang': [],
                          'Camilan': [],
                          'Makan Malam': [],
                        };

                        for (var doc in docs) {
                          final data = doc.data() as Map<String, dynamic>;
                          totalCalories += (data['totalCalories'] ?? 0).toDouble();
                          totalProtein += (data['totalProtein'] ?? 0).toDouble();
                          totalCarbs += (data['totalCarbs'] ?? 0).toDouble();
                          totalFat += (data['totalFat'] ?? 0).toDouble();

                          final rawSlot = data['mealSlot'] ?? 'Makan Siang';
                          String normalizedSlot = 'Makan Siang';
                          if (rawSlot.contains('Sarapan') || rawSlot == 'Makan 1') {
                            normalizedSlot = 'Sarapan';
                          } else if (rawSlot.contains('Siang') || rawSlot == 'Makan 2') {
                            normalizedSlot = 'Makan Siang';
                          } else if (rawSlot.contains('Camilan') || rawSlot.contains('Snack')) {
                            normalizedSlot = 'Camilan';
                          } else {
                            normalizedSlot = 'Makan Malam';
                          }

                          groupedMeals[normalizedSlot]?.add(doc);
                        }

                        return ListView(
                          padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
                          children: [
                            // 2. Daily Nutrition Summary Card
                            _buildDailySummaryCard(
                              totalCalories: totalCalories,
                              targetCalories: dailyCalTarget,
                              protein: totalProtein,
                              carbs: totalCarbs,
                              fat: totalFat,
                              date: _selectedDate,
                            ),
                            const SizedBox(height: 20),

                            // 3. Compact Food Timeline Grouping
                            if (docs.isEmpty)
                              _buildEmptyState(context)
                            else
                              ...groupedMeals.entries.map((entry) {
                                final slot = entry.key;
                                final slotDocs = entry.value;
                                if (slotDocs.isEmpty) return const SizedBox.shrink();

                                return _buildMealSlotSection(context, user.uid, slot, slotDocs);
                              }),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  // 1. Widget Horizontal Weekly Calendar Strip
  Widget _buildWeeklyCalendarStrip(Set<String> loggedDates) {
    final daysOfWeek = List.generate(7, (i) => _weekStartDate.add(Duration(days: i)));
    final monthTitle = DateFormat('MMMM yyyy', 'id_ID').format(_weekStartDate);

    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 12),
      child: Column(
        children: [
          // Header Minggu & Navigasi Bulan
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left_rounded, size: 22),
                onPressed: _previousWeek,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
              InkWell(
                onTap: _openDatePicker,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  child: Row(
                    children: [
                      Text(
                        monthTitle,
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark),
                      ),
                      const SizedBox(width: 4),
                      const Icon(Icons.arrow_drop_down_rounded, size: 20, color: AppColors.primary),
                    ],
                  ),
                ),
              ),
              IconButton(
                icon: const Icon(Icons.chevron_right_rounded, size: 22),
                onPressed: _nextWeek,
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // 7 Days Pill Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: daysOfWeek.map((day) {
              final bool isSelected = _selectedDate.year == day.year &&
                  _selectedDate.month == day.month &&
                  _selectedDate.day == day.day;
              final String dayKey = _formatDateKey(day);
              final bool hasLogs = loggedDates.contains(dayKey);
              final dayName = ['Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab', 'Min'][day.weekday - 1];

              return InkWell(
                onTap: () {
                  setState(() {
                    _selectedDate = DateTime(day.year, day.month, day.day);
                  });
                },
                borderRadius: BorderRadius.circular(14),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 44,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: isSelected ? AppColors.primary : Colors.transparent,
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        dayName,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white70 : Colors.grey.shade500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${day.day}',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: isSelected ? Colors.white : AppColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Dot indicator jika tanggal memiliki data log
                      Container(
                        width: 5,
                        height: 5,
                        decoration: BoxDecoration(
                          color: hasLogs
                              ? (isSelected ? Colors.white : AppColors.primary)
                              : Colors.transparent,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  // 2. Daily Nutrition Summary Card
  Widget _buildDailySummaryCard({
    required double totalCalories,
    required int targetCalories,
    required double protein,
    required double carbs,
    required double fat,
    required DateTime date,
  }) {
    final double progress = targetCalories > 0 ? (totalCalories / targetCalories).clamp(0.0, 1.0) : 0.0;
    final int remaining = (targetCalories - totalCalories).round();
    final bool isExceeded = remaining < 0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                DateFormat('EEEE, dd MMMM yyyy', 'id_ID').format(date),
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.textMuted),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isExceeded
                      ? Colors.red.withValues(alpha: 0.1)
                      : AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  isExceeded ? 'Lebih ${remaining.abs()} kcal' : 'Sisa $remaining kcal',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isExceeded ? Colors.red : AppColors.primary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Total Kalori Dominan
          Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${totalCalories.round()}',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: AppColors.textDark, letterSpacing: -1),
              ),
              const SizedBox(width: 4),
              Text(
                '/ $targetCalories kcal',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: AppColors.textMuted),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}%',
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Progress Bar Kalori
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: Colors.grey.shade100,
              valueColor: AlwaysStoppedAnimation<Color>(isExceeded ? Colors.redAccent : AppColors.primary),
            ),
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),
          const SizedBox(height: 12),

          // Tiga Kolom Makronutrisi Ringkas
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildMacroStat('Protein', '${protein.toStringAsFixed(1)}g', Colors.blue.shade700),
              _buildMacroStat('Karbohidrat', '${carbs.toStringAsFixed(1)}g', Colors.amber.shade800),
              _buildMacroStat('Lemak', '${fat.toStringAsFixed(1)}g', Colors.red.shade600),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroStat(String label, String value, Color color) {
    return Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 11, color: AppColors.textMuted)),
        const SizedBox(height: 2),
        Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: color)),
      ],
    );
  }

  // 3. Compact Food Timeline Grouping Section
  Widget _buildMealSlotSection(
    BuildContext context,
    String userId,
    String slotName,
    List<DocumentSnapshot> docs,
  ) {
    IconData icon;
    Color iconColor;

    switch (slotName) {
      case 'Sarapan':
        icon = Icons.wb_sunny_outlined;
        iconColor = Colors.orange;
        break;
      case 'Makan Siang':
        icon = Icons.restaurant_rounded;
        iconColor = AppColors.primary;
        break;
      case 'Camilan':
        icon = Icons.cookie_outlined;
        iconColor = Colors.purple;
        break;
      default:
        icon = Icons.nightlight_round_outlined;
        iconColor = Colors.indigo;
    }

    double slotCalories = 0;
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      slotCalories += (data['totalCalories'] ?? 0).toDouble();
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Sesi
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 8),
                Text(
                  slotName,
                  style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                ),
                const Spacer(),
                Text(
                  '${slotCalories.round()} kcal',
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.textDark),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: Color(0xFFF1F5F9)),

          // List Items Compact
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: docs.length,
            separatorBuilder: (context, index) => const Divider(height: 1, color: Color(0xFFF1F5F9)),
            itemBuilder: (context, index) {
              final doc = docs[index];
              final data = doc.data() as Map<String, dynamic>;
              final cal = (data['totalCalories'] ?? 0).toDouble();
              final items = data['items'] as List<dynamic>? ?? [];

              String foodName = 'Makanan';
              String portionDesc = '1 porsi';
              if (items.isNotEmpty) {
                final first = items[0];
                foodName = first['name'] ?? 'Makanan';
                if (items.length > 1) {
                  foodName = '$foodName + ${items.length - 1} lainnya';
                }
                final double grams = (first['portion'] ?? 100).toDouble();
                portionDesc = '${grams.round()}g';
              }

              final timestamp = data['timestamp'] as Timestamp?;
              final timeStr = timestamp != null
                  ? DateFormat('HH:mm').format(timestamp.toDate())
                  : '-';

              return InkWell(
                onTap: () => _showManualEntryModal(editDoc: doc),
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      // Kolom Kiri: Waktu
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade100,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          timeStr,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.grey.shade600),
                        ),
                      ),
                      const SizedBox(width: 12),

                      // Kolom Tengah: Nama & Porsi
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              foodName,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textDark),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              portionDesc,
                              style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
                            ),
                          ],
                        ),
                      ),

                      // Kolom Kanan: Kalori & Aksi Hapus
                      Text(
                        '+${cal.round()} kcal',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: AppColors.primary),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        icon: const Icon(Icons.delete_outline_rounded, size: 18, color: Colors.grey),
                        onPressed: () => _confirmDelete(context, doc.id, userId),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // 4. Empty State
  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Icon(Icons.restaurant_outlined, size: 48, color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum ada catatan makanan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
            const SizedBox(height: 6),
            Text(
              'Belum ada makanan yang dicatat pada tanggal ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate)}.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const ScannerScreen()),
                      );
                    },
                    icon: const Icon(Icons.camera_alt_outlined, size: 18),
                    label: const Text('Scan Makanan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.primary,
                      side: const BorderSide(color: AppColors.primary),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => _showManualEntryModal(),
                    icon: const Icon(Icons.edit_note_rounded, size: 18),
                    label: const Text('Catat Manual', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primary,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
