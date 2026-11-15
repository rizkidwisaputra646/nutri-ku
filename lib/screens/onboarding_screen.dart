import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/theme.dart';
import '../services/profile_service.dart';
import '../services/nutrition_calculator.dart';
import '../models/user_profile.dart';
import '../services/notification_service.dart';
import 'main_nav.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isEditing;
  final UserProfile? existingProfile;

  const OnboardingScreen({
    super.key,
    this.isEditing = false,
    this.existingProfile,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  final ProfileService _profileService = ProfileService();

  int _currentStep = 0;
  bool _isLoading = false;

  // Form States & Controllers
  String _gender = 'male';
  late TextEditingController _ageController;
  late TextEditingController _heightController;
  late TextEditingController _weightController;

  String _activityLevel = 'light';
  String _goal = 'maintain';
  int _mealsPerDay = 3;

  @override
  void initState() {
    super.initState();
    final p = widget.existingProfile;
    _gender = p?.gender ?? 'male';
    _ageController = TextEditingController(text: (p?.age ?? 24).toString());
    _heightController = TextEditingController(text: (p?.height.round() ?? 170).toString());
    _weightController = TextEditingController(text: (p?.weight.toStringAsFixed(1) ?? '65.0'));
    _activityLevel = p?.activityLevel ?? 'light';
    _goal = p?.goal ?? 'maintain';
    _mealsPerDay = p?.mealsPerDay ?? 3;
  }

  @override
  void dispose() {
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _pageController.dispose();
    super.dispose();
  }

  int get _age => int.tryParse(_ageController.text) ?? 24;
  double get _height => double.tryParse(_heightController.text) ?? 170.0;
  double get _weight => double.tryParse(_weightController.text) ?? 65.0;

  void _nextStep() {
    FocusScope.of(context).unfocus();
    if (_currentStep < 3) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    } else {
      _saveProfile();
    }
  }

  void _prevStep() {
    FocusScope.of(context).unfocus();
    if (_currentStep > 0) {
      _pageController.previousPage(
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeInOutCubic,
      );
    }
  }

  Future<void> _saveProfile() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    if (_age < 10 || _age > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon masukkan usia yang valid (10-100 tahun)')),
      );
      return;
    }

    if (_height < 100 || _height > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon masukkan tinggi badan yang valid (100-250 cm)')),
      );
      return;
    }

    if (_weight < 25 || _weight > 250) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Mohon masukkan berat badan yang valid (25-250 kg)')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await _profileService.saveUserProfile(
        uid: user.uid,
        gender: _gender,
        age: _age,
        height: _height,
        weight: _weight,
        activityLevel: _activityLevel,
        goal: _goal,
        mealsPerDay: _mealsPerDay,
      );

      // Otomatis sinkronkan alarm pengingat jam makan adaptif
      await NotificationService().scheduleAdaptiveMealReminders(
        mealsPerDay: _mealsPerDay,
        isEnabled: true,
      );

      if (!mounted) return;

      if (widget.isEditing) {
        Navigator.pop(context, true);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Target nutrisi berhasil diperbarui!'),
            backgroundColor: AppColors.primary,
          ),
        );
      } else {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const MainNav()),
        );
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyimpan profil: $e')),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: _currentStep > 0
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: AppColors.textDark),
                onPressed: _prevStep,
              )
            : (widget.isEditing
                ? IconButton(
                    icon: const Icon(Icons.close_rounded, color: AppColors.textDark),
                    onPressed: () => Navigator.pop(context),
                  )
                : null),
        title: Text(
          widget.isEditing ? 'Ubah Profil Nutrisi' : 'Penilaian Nutrisi',
          style: textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: AppColors.textDark,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(4.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            child: LinearProgressIndicator(
              value: (_currentStep + 1) / 4,
              backgroundColor: Colors.grey.shade200,
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primary),
            ),
          ),
        ),
      ),
      body: PageView(
        controller: _pageController,
        physics: const NeverScrollableScrollPhysics(),
        onPageChanged: (idx) => setState(() => _currentStep = idx),
        children: [
          _buildAnimatedStep(0, _buildStep1GenderAge(textTheme)),
          _buildAnimatedStep(1, _buildStep2BodyMetrics(textTheme)),
          _buildAnimatedStep(2, _buildStep3Activity(textTheme)),
          _buildAnimatedStep(3, _buildStep4GoalAndMeals(textTheme)),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              onPressed: _isLoading ? null : _nextStep,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
                    )
                  : Text(
                      _currentStep == 3 ? (widget.isEditing ? 'Simpan Perubahan' : 'Selesai & Mulai') : 'Lanjut',
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedStep(int stepIndex, Widget child) {
    return AnimatedOpacity(
      duration: const Duration(milliseconds: 400),
      opacity: _currentStep == stepIndex ? 1.0 : 0.0,
      curve: Curves.easeOut,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 350),
        offset: _currentStep == stepIndex ? Offset.zero : const Offset(0.05, 0),
        curve: Curves.easeOutCubic,
        child: child,
      ),
    );
  }

  // STEP 1: Gender & Usia (Input Manual)
  Widget _buildStep1GenderAge(TextTheme textTheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Informasi Dasar',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Data ini digunakan untuk menghitung laju metabolisme basal (BMR) Anda.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 32),

          // Pilihan Gender
          Text('Jenis Kelamin', style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildSelectCard(
                  title: 'Laki-laki',
                  icon: Icons.male_rounded,
                  isSelected: _gender == 'male',
                  onTap: () => setState(() => _gender = 'male'),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildSelectCard(
                  title: 'Perempuan',
                  icon: Icons.female_rounded,
                  isSelected: _gender == 'female',
                  onTap: () => setState(() => _gender = 'female'),
                ),
              ),
            ],
          ),

          const SizedBox(height: 32),

          // Input Form Usia Manual
          _buildInputFieldCard(
            label: 'Usia Anda',
            hint: 'Contoh: 24',
            unit: 'tahun',
            controller: _ageController,
            icon: Icons.cake_outlined,
            keyboardType: TextInputType.number,
            quickChips: [18, 21, 25, 30, 35, 40],
            onChipTap: (val) {
              setState(() => _ageController.text = val.toString());
            },
          ),
        ],
      ),
    );
  }

  // STEP 2: Tinggi & Berat Badan (Input Manual)
  Widget _buildStep2BodyMetrics(TextTheme textTheme) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Postur Tubuh',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Ketik langsung tinggi dan berat badan Anda pada kolom di bawah.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 28),

          // Input Form Tinggi Badan
          _buildInputFieldCard(
            label: 'Tinggi Badan',
            hint: 'Contoh: 170',
            unit: 'cm',
            controller: _heightController,
            icon: Icons.height_rounded,
            keyboardType: TextInputType.number,
            quickChips: [155, 160, 165, 170, 175, 180],
            onChipTap: (val) {
              setState(() => _heightController.text = val.toString());
            },
          ),

          const SizedBox(height: 20),

          // Input Form Berat Badan
          _buildInputFieldCard(
            label: 'Berat Badan',
            hint: 'Contoh: 65.5',
            unit: 'kg',
            controller: _weightController,
            icon: Icons.monitor_weight_outlined,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            quickChips: [50, 55, 60, 65, 70, 75],
            onChipTap: (val) {
              setState(() => _weightController.text = val.toString());
            },
          ),
        ],
      ),
    );
  }

  // STEP 3: Tingkat Aktivitas
  Widget _buildStep3Activity(TextTheme textTheme) {
    final activities = [
      {'id': 'sedentary', 'title': 'Sangat Sedikit Gerak', 'desc': 'Banyak duduk, jarang atau hampir tidak pernah olahraga.'},
      {'id': 'light', 'title': 'Aktivitas Ringan', 'desc': 'Olahraga ringan 1 - 3 hari per minggu.'},
      {'id': 'moderate', 'title': 'Aktivitas Sedang', 'desc': 'Olahraga aktif 3 - 5 hari per minggu.'},
      {'id': 'very_active', 'title': 'Sangat Aktif', 'desc': 'Latihan fisik berat atau atletik 6 - 7 hari per minggu.'},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Tingkat Aktivitas Harian',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Tingkat aktivitas menentukan kebutuhan energi harian (TDEE).',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 24),
          ...activities.map((act) {
            final isSelected = _activityLevel == act['id'];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                child: InkWell(
                  onTap: () => setState(() => _activityLevel = act['id'] as String),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withValues(alpha: 0.04) : Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.grey.shade200,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                            key: ValueKey(isSelected),
                            color: isSelected ? AppColors.primary : Colors.grey.shade400,
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                act['title'] as String,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? AppColors.primary : AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                act['desc'] as String,
                                style: TextStyle(fontSize: 12, color: Colors.grey.shade600),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
        ],
      ),
    );
  }

  // STEP 4: Target Diet & Frekuensi Makan
  Widget _buildStep4GoalAndMeals(TextTheme textTheme) {
    final bmr = NutritionCalculator.calculateBMR(
      gender: _gender,
      weightKg: _weight,
      heightCm: _height,
      age: _age,
    );
    final tdee = NutritionCalculator.calculateTDEE(bmr: bmr, activityLevel: _activityLevel);
    final targetCal = NutritionCalculator.calculateDailyCalorieTarget(tdee: tdee, goal: _goal, gender: _gender);

    final goals = [
      {'id': 'loss', 'title': 'Turunkan Berat Badan', 'desc': 'Defisit 400 kcal per hari secara aman'},
      {'id': 'maintain', 'title': 'Pertahankan Berat Badan', 'desc': 'Jaga metabolisme dan stamina stabil'},
      {'id': 'gain', 'title': 'Naikkan Berat Badan', 'desc': 'Surplus 400 kcal untuk bangun massa'},
    ];

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Target & Pola Makan',
            style: textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textDark),
          ),
          const SizedBox(height: 8),
          Text(
            'Pilih tujuan diet dan frekuensi makan yang paling sesuai rutinitas Anda.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
          ),
          const SizedBox(height: 20),

          Text('Tujuan Diet', style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          ...goals.map((g) {
            final isSelected = _goal == g['id'];
            return Padding(
              padding: const EdgeInsets.only(bottom: 10.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                child: InkWell(
                  onTap: () => setState(() => _goal = g['id'] as String),
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    decoration: BoxDecoration(
                      color: isSelected ? AppColors.primary.withValues(alpha: 0.04) : Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected ? AppColors.primary : Colors.grey.shade200,
                        width: isSelected ? 2 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isSelected ? Icons.check_circle_rounded : Icons.radio_button_off_rounded,
                          color: isSelected ? AppColors.primary : Colors.grey.shade400,
                          size: 20,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                g['title'] as String,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isSelected ? AppColors.primary : AppColors.textDark,
                                ),
                              ),
                              Text(g['desc'] as String, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),

          const SizedBox(height: 20),

          Text('Berapa Kali Makan Sehari?', style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSelectCard(
                  title: '2x Sehari\n(Fasting)',
                  icon: Icons.timer_outlined,
                  isSelected: _mealsPerDay == 2,
                  onTap: () => setState(() => _mealsPerDay = 2),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSelectCard(
                  title: '3x Sehari\n(Standar)',
                  icon: Icons.restaurant_rounded,
                  isSelected: _mealsPerDay == 3,
                  onTap: () => setState(() => _mealsPerDay = 3),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildSelectCard(
                  title: '4x Sehari\n(+ Snack)',
                  icon: Icons.coffee_rounded,
                  isSelected: _mealsPerDay == 4,
                  onTap: () => setState(() => _mealsPerDay = 4),
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),

          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_fire_department_rounded, color: AppColors.primary, size: 36),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Target Rekomendasi Kalori',
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary),
                      ),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        child: Text(
                          '$targetCal kcal / hari',
                          key: ValueKey(targetCal),
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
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
    );
  }

  // Komponen Input Form Manual yang Bersih & Cepat Diketik
  Widget _buildInputFieldCard({
    required String label,
    required String hint,
    required String unit,
    required TextEditingController controller,
    required IconData icon,
    required TextInputType keyboardType,
    required List<int> quickChips,
    required Function(int) onChipTap,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.textDark)),
          const SizedBox(height: 12),
          // Form Input Text Field Langsung
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.primary, size: 22),
                const SizedBox(width: 12),
                Expanded(
                  child: TextField(
                    controller: controller,
                    keyboardType: keyboardType,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                    ),
                    decoration: InputDecoration(
                      hintText: hint,
                      border: InputBorder.none,
                      isDense: true,
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: Colors.grey.shade200),
                  ),
                  child: Text(
                    unit,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Quick Chips (Opsional untuk kecepatan input)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: quickChips.map((chipVal) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: InkWell(
                    onTap: () => onChipTap(chipVal),
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Text(
                        '$chipVal $unit',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.grey.shade700,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSelectCard({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 12),
          decoration: BoxDecoration(
            color: isSelected ? AppColors.primary.withValues(alpha: 0.04) : Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.grey.shade200,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Column(
            children: [
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Icon(
                  icon,
                  key: ValueKey(isSelected),
                  size: 32,
                  color: isSelected ? AppColors.primary : Colors.grey.shade400,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? AppColors.primary : AppColors.textDark,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
