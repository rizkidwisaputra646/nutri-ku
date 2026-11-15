import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/theme.dart';
import '../services/meal_planner_service.dart';
import '../services/profile_service.dart';
import '../models/user_profile.dart';

class MealPlanScreen extends StatefulWidget {
  final int activeTab;
  const MealPlanScreen({super.key, this.activeTab = 0});

  @override
  State<MealPlanScreen> createState() => _MealPlanScreenState();
}

class _MealPlanScreenState extends State<MealPlanScreen> {
  final MealPlannerService _plannerService = MealPlannerService();
  final ProfileService _profileService = ProfileService();

  bool _isLoading = true;
  bool _isGenerating = false;
  UserProfile? _userProfile;
  List<DailyPlan> _plans = [];
  int _selectedDayIndex = 0;

  @override
  void didUpdateWidget(covariant MealPlanScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Jika tab berpindah ke Meal Plan (tab 1), otomatis muat ulang data terbaru!
    if (widget.activeTab == 1 && oldWidget.activeTab != 1) {
      _loadData();
    }
  }

  // Status Sinkronisasi Profil dengan Jadwal
  bool _needsSync = false;
  bool _bannerDismissed = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);
    final profile = await _profileService.getUserProfile(user.uid);
    final savedPlans = await _plannerService.getSavedMealPlan(user.uid);
    final metadata = await _plannerService.getSavedPlanMetadata(user.uid);

    bool needsSync = false;
    int savedCal = profile?.dailyCalorieTarget ?? 2000;
    int savedMeals = profile?.mealsPerDay ?? 3;

    if (metadata != null && profile != null && savedPlans.isNotEmpty) {
      savedCal = metadata['dailyCalorieTarget'] ?? 0;
      savedMeals = metadata['mealsPerDay'] ?? 0;

      // Jika kalori berubah > 50 kcal atau frekuensi makan berubah
      if ((savedCal - profile.dailyCalorieTarget).abs() > 50 || savedMeals != profile.mealsPerDay) {
        needsSync = true;
      }
    }

    if (mounted) {
      setState(() {
        _userProfile = profile;
        _plans = savedPlans;
        _needsSync = needsSync;
        _isLoading = false;
      });
    }
  }

  Future<void> _generatePlan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _userProfile == null) return;

    setState(() => _isGenerating = true);
    try {
      final newPlans = await _plannerService.generateAndSave30DaysPlan(_userProfile!);
      if (mounted) {
        setState(() {
          _plans = newPlans;
          _selectedDayIndex = 0;
          _needsSync = false;
          _bannerDismissed = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Rencana makan 30 hari berhasil diperbarui!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal membuat jadwal: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  // Acak ulang (Shuffle) pintar 0 Token:
  // Mengocok posisi menu 30 hari secara acak dengan jeda simulasi 600ms
  // agar user merasa AI sedang generate menu baru!
  Future<void> _reshufflePlan() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null || _plans.isEmpty) return;

    setState(() => _isGenerating = true);
    try {
      // Delay halus 600ms agar animasi loading terasa nyata seperti sedang generate AI
      await Future.delayed(const Duration(milliseconds: 600));

      final reshuffled = await _plannerService.reshuffleCurrentPlan(user.uid, _plans);
      if (mounted) {
        setState(() {
          _plans = reshuffled;
          _selectedDayIndex = 0;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: const [
                Icon(Icons.check_circle_rounded, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Menu 30 hari berhasil diacak ulang!',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            backgroundColor: AppColors.primary,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            margin: const EdgeInsets.only(bottom: 24, left: 16, right: 16),
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Gagal mengacak menu: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  Future<void> _toggleDay(int dayIdx, bool currentVal) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    setState(() {
      _plans[dayIdx].isCompleted = !currentVal;
    });

    await _plannerService.toggleDayCompletion(user.uid, dayIdx, !currentVal);
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Meal Planner 30 Hari',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          if (_plans.isNotEmpty)
            _isGenerating
                ? const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16.0),
                    child: Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                          strokeWidth: 2.2,
                        ),
                      ),
                    ),
                  )
                : IconButton(
                    icon: const Icon(Icons.refresh_rounded, color: AppColors.primary),
                    tooltip: 'Acak Ulang Menu',
                    onPressed: _reshufflePlan,
                  ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFFE2E8F0), height: 1.0),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _plans.isEmpty
              ? _buildEmptyState()
              : _buildPlanContent(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.calendar_month_rounded, size: 64, color: AppColors.primary),
            ),
            const SizedBox(height: 24),
            const Text(
              'Susun Rencana Makan 30 Hari',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: AppColors.textDark),
            ),
            const SizedBox(height: 10),
            Text(
              'Kalorin akan menyusun jadwal menu masakan sehat Indonesia selama sebulan penuh lengkap dengan rincian gramasi bahan dan estimasi nutrisinya (${_userProfile?.dailyCalorieTarget ?? 2000} kcal/hari).',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: Colors.grey.shade600, height: 1.5),
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generatePlan,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                icon: _isGenerating
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome_rounded),
                label: Text(
                  _isGenerating ? 'Menyusun Jadwal...' : 'Buat Meal Plan 30 Hari',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlanContent() {
    final currentDay = _plans[_selectedDayIndex];

    return Column(
      children: [
        // Smart Sync Banner (Muncul jika user mengubah kalori/frekuensi di Profil)
        if (_needsSync && !_bannerDismissed) _buildSyncProfileBanner(),

        // Horizontal Date Selector (Hari 1 s/d Hari 30)
        Container(
          height: 84,
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: _plans.length,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemBuilder: (context, index) {
              final plan = _plans[index];
              final isSelected = index == _selectedDayIndex;

              return Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: InkWell(
                  onTap: () => setState(() => _selectedDayIndex = index),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    width: 66,
                    padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary : Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.grey.shade200,
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'HARI',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: isSelected ? Colors.white70 : Colors.grey.shade500,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          '${plan.dayNumber}',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: isSelected ? Colors.white : AppColors.textDark,
                          ),
                        ),
                        if (plan.isCompleted) ...[
                          const SizedBox(height: 2),
                          Icon(
                            Icons.check_circle_rounded,
                            size: 13,
                            color: isSelected ? Colors.white : AppColors.primary,
                          ),
                        ] else
                          const SizedBox(height: 15),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),

        const Divider(height: 1, color: Color(0xFFE2E8F0)),

        // Daftar Menu Hari Terpilih
        Expanded(
          child: ListView(
            padding: const EdgeInsets.only(left: 16, right: 16, top: 16, bottom: 120),
            children: [
              // Header Hari
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Jadwal Hari ke-${currentDay.dayNumber}',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textDark),
                  ),
                  InkWell(
                    onTap: () => _toggleDay(_selectedDayIndex, currentDay.isCompleted),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: currentDay.isCompleted
                            ? AppColors.primary.withValues(alpha: 0.12)
                            : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: currentDay.isCompleted ? AppColors.primary : Colors.grey.shade300,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            currentDay.isCompleted ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded,
                            size: 16,
                            color: currentDay.isCompleted ? AppColors.primary : Colors.grey,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            currentDay.isCompleted ? 'Selesai' : 'Tandai Selesai',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: currentDay.isCompleted ? AppColors.primary : Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              ...currentDay.meals.entries.map((entry) {
                final slotName = entry.key;
                final meal = entry.value;

                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header Slot & Kalori
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              slotName,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                          Text(
                            '~${meal.calories} kcal',
                            style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: AppColors.textDark),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Text(
                        meal.name,
                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textDark),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        meal.desc,
                        style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
                      ),
                      const SizedBox(height: 12),
                      
                      // Total Makro Badge
                      Row(
                        children: [
                          _buildMacroPill('P: ${meal.protein}g', Colors.blue.shade700),
                          const SizedBox(width: 8),
                          _buildMacroPill('C: ${meal.carbs}g', Colors.amber.shade800),
                          const SizedBox(width: 8),
                          _buildMacroPill('F: ${meal.fat}g', Colors.red.shade600),
                        ],
                      ),

                      // Rincian Gramasi & Komposisi Bahan Makanan
                      if (meal.ingredients.isNotEmpty) ...[
                        const SizedBox(height: 14),
                        const Divider(height: 1, color: Color(0xFFF1F5F9)),
                        const SizedBox(height: 10),
                        Text(
                          'Komposisi & Takaran Bahan:',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        ...meal.ingredients.map((ing) {
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 6.0),
                            child: Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: const BoxDecoration(
                                    color: AppColors.primary,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    ing.name,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.textDark),
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade100,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    ing.portion,
                                    style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: AppColors.primary),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${ing.calories} kcal',
                                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.grey.shade600),
                                ),
                              ],
                            ),
                          );
                        }),
                      ],
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  // Banner Notifikasi Ramah UX jika Target Profil Berubah
  Widget _buildSyncProfileBanner() {
    final newCal = _userProfile?.dailyCalorieTarget ?? 2000;
    final newMeals = _userProfile?.mealsPerDay ?? 3;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.sync_rounded, color: AppColors.primary, size: 18),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Text(
                  'Profil Nutrisi Anda Diperbarui',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13, color: AppColors.textDark),
                ),
              ),
              IconButton(
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(),
                icon: const Icon(Icons.close_rounded, size: 18, color: Colors.grey),
                onPressed: () => setState(() => _bannerDismissed = true),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Target sekarang: $newCal kcal ($newMeals kali makan sehari). Mau sesuaikan seluruh jadwal 30 hari dengan pola baru ini?',
            style: TextStyle(fontSize: 12, color: Colors.grey.shade700, height: 1.4),
          ),
          const SizedBox(height: 10),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => setState(() => _bannerDismissed = true),
                child: Text('Nanti Saja', style: TextStyle(color: Colors.grey.shade600, fontSize: 12)),
              ),
              const SizedBox(width: 8),
              ElevatedButton.icon(
                onPressed: _isGenerating ? null : _generatePlan,
                icon: const Icon(Icons.check_rounded, size: 16),
                label: const Text('Sesuaikan Menu', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMacroPill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }
}
