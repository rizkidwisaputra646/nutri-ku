import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import '../core/theme.dart';
import '../services/auth_service.dart';
import '../services/profile_service.dart';
import '../services/notification_service.dart';
import 'onboarding_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String? _fcmToken;

  @override
  void initState() {
    super.initState();
    _loadFcmToken();
  }

  Future<void> _loadFcmToken() async {
    try {
      final token = await FirebaseMessaging.instance.getToken();
      if (mounted) {
        setState(() => _fcmToken = token);
      }
    } catch (e) {
      debugPrint('Error getting FCM token: $e');
    }
  }

  Future<void> _logout(BuildContext context) async {
    final authService = AuthService();
    await authService.signOut();
  }

  // Dialog Edit Target Nutrisi langsung dari Profile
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

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final textTheme = Theme.of(context).textTheme;

    if (user == null) {
      return const Center(child: Text("Not logged in"));
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Profil Saya',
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
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance.collection('users').doc(user.uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          if (snapshot.hasError || !snapshot.hasData || !snapshot.data!.exists) {
            return const Center(child: Text('Gagal memuat profil.'));
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final name = data['name'] ?? user.displayName ?? 'Pengguna Kalorin';
          final email = data['email'] ?? user.email ?? '';
          final calTarget = data['dailyCalorieTarget'] ?? 2000;
          final protein = data['proteinTarget'] ?? 150;
          final carbs = data['carbsTarget'] ?? 200;
          final fat = data['fatTarget'] ?? 60;

          return SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0, bottom: 120.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile Banner Bersih
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.08),
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary, width: 2),
                        ),
                        child: Center(
                          child: Text(
                            name.isNotEmpty ? name[0].toUpperCase() : 'U',
                            style: textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              email,
                              style: textTheme.bodyMedium?.copyWith(
                                color: AppColors.textMuted,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // // Card Khusus FCM Token (Untuk Pengujian & Dosen)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: AppColors.primary.withValues(alpha: 0.1),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.token_rounded, color: AppColors.primary, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Firebase Cloud Messaging (FCM)',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: AppColors.textDark,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Token perangkat unik untuk mengirim notifikasi uji coba langsung dari Firebase Console:',
                        style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE2E8F0)),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                _fcmToken ?? 'Memuat token...',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontFamily: 'monospace',
                                  color: Color(0xFF334155),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (_fcmToken != null) ...[
                              const SizedBox(width: 8),
                              InkWell(
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: _fcmToken!));
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('FCM Token berhasil disalin! Silakan paste di Firebase Console.'),
                                      backgroundColor: AppColors.primary,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.primary,
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.copy_rounded, color: Colors.white, size: 12),
                                      SizedBox(width: 4),
                                      Text('Salin', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Grid of Nutrition Targets (4 Cards)
                Text(
                  'Target Nutrisi Harian',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 16,
                  mainAxisSpacing: 16,
                  childAspectRatio: 1.25,
                  children: [
                    _buildGridStatCard(
                      context,
                      value: '$calTarget kcal',
                      label: 'Target Kalori',
                      icon: Icons.local_fire_department_rounded,
                      iconColor: AppColors.primary,
                      iconBgColor: AppColors.primary.withValues(alpha: 0.1),
                    ),
                    _buildGridStatCard(
                      context,
                      value: '${protein}g',
                      label: 'Target Protein',
                      icon: Icons.fitness_center_rounded,
                      iconColor: AppColors.macroProtein,
                      iconBgColor: AppColors.macroProtein.withValues(alpha: 0.1),
                    ),
                    _buildGridStatCard(
                      context,
                      value: '${carbs}g',
                      label: 'Target Karbohidrat',
                      icon: Icons.cookie_outlined,
                      iconColor: AppColors.macroCarbs,
                      iconBgColor: AppColors.macroCarbs.withValues(alpha: 0.1),
                    ),
                    _buildGridStatCard(
                      context,
                      value: '${fat}g',
                      label: 'Target Lemak',
                      icon: Icons.opacity_rounded,
                      iconColor: AppColors.macroFat,
                      iconBgColor: AppColors.macroFat.withValues(alpha: 0.12),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // App Actions Settings Card
                Text(
                  'Pengaturan & Notifikasi',
                  style: textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColors.textDark,
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    children: [
                      _buildActionTile(
                        context,
                        icon: Icons.accessibility_new_rounded,
                        iconColor: AppColors.primary,
                        title: 'Hitung Ulang Profil & Kalori',
                        onTap: () async {
                          final currentProfile = await ProfileService().getUserProfile(user.uid);
                          if (context.mounted) {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => OnboardingScreen(
                                  isEditing: true,
                                  existingProfile: currentProfile,
                                ),
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
                      _buildActionTile(
                        context,
                        icon: Icons.edit_note_rounded,
                        iconColor: AppColors.primary,
                        title: 'Atur Target Nutrisi Manual',
                        onTap: () => _showEditTargetsDialog(
                          context: context,
                          uid: user.uid,
                          currentCalorie: calTarget,
                          currentProtein: protein,
                          currentCarbs: carbs,
                          currentFat: fat,
                        ),
                      ),
                      const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
                      _buildActionTile(
                        context,
                        icon: Icons.notifications_active_outlined,
                        iconColor: AppColors.primary,
                        title: 'Kirim Notifikasi Tes Lokal',
                        onTap: () async {
                          await NotificationService().showInstantNotification(
                            title: 'Halo dari Kalorin! 👋',
                            body: 'Pengingat nutrisi Anda siap memantau pola makan sehat hari ini.',
                          );
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Notifikasi tes berhasil dikirim!'),
                                backgroundColor: AppColors.primary,
                              ),
                            );
                          }
                        },
                      ),
                      const Divider(color: Color(0xFFF1F5F9), height: 1, thickness: 1),
                      _buildActionTile(
                        context,
                        icon: Icons.logout_rounded,
                        iconColor: Colors.redAccent,
                        title: 'Keluar dari Akun (Logout)',
                        textColor: Colors.redAccent,
                        onTap: () => _logout(context),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildGridStatCard(
    BuildContext context, {
    required String value,
    required String label,
    required IconData icon,
    required Color iconColor,
    required Color iconBgColor,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconBgColor,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w500,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String title,
    Color? textColor,
    required VoidCallback onTap,
  }) {
    final textTheme = Theme.of(context).textTheme;
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: iconColor.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, size: 20, color: iconColor),
      ),
      title: Text(
        title,
        style: textTheme.bodyMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: textColor ?? AppColors.textDark,
        ),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, color: AppColors.textMuted, size: 20),
      onTap: onTap,
    );
  }
}
