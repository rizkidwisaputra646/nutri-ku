import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/food_log_service.dart';
import '../core/theme.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;
    final textTheme = Theme.of(context).textTheme;
    if (user == null) {
      return const Scaffold(body: Center(child: Text("Sesi telah berakhir.")));
    }

    final List<DateTime> last7Days = List.generate(
      7,
      (index) => DateTime.now().subtract(Duration(days: 6 - index)),
    );

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(
          'Weekly Insights',
          style: textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
            color: AppColors.textDark,
            letterSpacing: -0.5,
          ),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(color: const Color(0xFFE2E8F0), height: 1.0),
        ),
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .snapshots(),
        builder: (context, userSnapshot) {
          if (userSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primary));
          }

          final userData = userSnapshot.data?.data() as Map<String, dynamic>? ?? {};
          final int calorieTarget = userData['dailyCalorieTarget'] ?? 2000;
          final int proteinTarget = userData['proteinTarget'] ?? 150;
          final int carbsTarget = userData['carbsTarget'] ?? 200;
          final int fatTarget = userData['fatTarget'] ?? 60;

          return StreamBuilder<QuerySnapshot>(
            stream: FoodLogService().getWeeklyLogsStream(user.uid),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: AppColors.primary));
              }

              final docs = snapshot.data?.docs ?? [];

              // ── Aggregate per day ───────────────────────────────────────────
              final Map<String, double> dailyCalories = {};
              final Map<String, double> dailyProtein = {};
              final Map<String, double> dailyCarbs = {};
              final Map<String, double> dailyFat = {};

              for (var doc in docs) {
                final data = doc.data() as Map<String, dynamic>;
                final dateStr = data['date'] as String?;
                if (dateStr == null) continue;
                dailyCalories[dateStr] = (dailyCalories[dateStr] ?? 0) + (data['totalCalories'] ?? 0).toDouble();
                dailyProtein[dateStr] = (dailyProtein[dateStr] ?? 0) + (data['totalProtein'] ?? 0).toDouble();
                dailyCarbs[dateStr] = (dailyCarbs[dateStr] ?? 0) + (data['totalCarbs'] ?? 0).toDouble();
                dailyFat[dateStr] = (dailyFat[dateStr] ?? 0) + (data['totalFat'] ?? 0).toDouble();
              }

              final daysShort = ['Min', 'Sen', 'Sel', 'Rab', 'Kam', 'Jum', 'Sab'];
              final daysFull = ['Minggu', 'Senin', 'Selasa', 'Rabu', 'Kamis', 'Jumat', 'Sabtu'];

              List<Map<String, dynamic>> chartData = [];
              double maxCal = 0, totalCalSum = 0, totalProteinSum = 0, totalCarbsSum = 0, totalFatSum = 0;
              String highestDayName = "-";
              double highestDayCal = 0;
              String lowestDayName = "-";
              double lowestDayCal = double.infinity;
              bool hasData = false;
              int activeDays = 0;

              for (var day in last7Days) {
                final dateStr = day.toIso8601String().substring(0, 10);
                final cals = dailyCalories[dateStr] ?? 0.0;
                totalCalSum += cals;
                totalProteinSum += dailyProtein[dateStr] ?? 0.0;
                totalCarbsSum += dailyCarbs[dateStr] ?? 0.0;
                totalFatSum += dailyFat[dateStr] ?? 0.0;
                if (cals > 0) { hasData = true; activeDays++; }
                if (cals > maxCal) maxCal = cals;
                if (cals > highestDayCal) {
                  highestDayCal = cals;
                  highestDayName = "${daysFull[day.weekday % 7]}, ${day.day}/${day.month}";
                }
                if (cals < lowestDayCal) {
                  lowestDayCal = cals;
                  lowestDayName = "${daysFull[day.weekday % 7]}, ${day.day}/${day.month}";
                }
                chartData.add({'label': daysShort[day.weekday % 7], 'calories': cals, 'date': day});
              }

              if (lowestDayCal == double.infinity) { lowestDayCal = 0; lowestDayName = "-"; }

              final double avgCal = activeDays > 0 ? totalCalSum / activeDays : 0;
              final double avgProtein = activeDays > 0 ? totalProteinSum / activeDays : 0;
              final double avgCarbs = activeDays > 0 ? totalCarbsSum / activeDays : 0;
              final double avgFat = activeDays > 0 ? totalFatSum / activeDays : 0;
              final double chartMax = maxCal > calorieTarget ? maxCal : calorieTarget.toDouble();

              return SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 20.0, bottom: 120.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [

                    // ─── Section label ──────────────────────────────────────
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.08),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.bar_chart_rounded, size: 18, color: AppColors.primary),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '7 Hari Terakhir',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              hasData ? '$activeDays dari 7 hari tercatat' : 'Belum ada data minggu ini',
                              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),

                    // ─── Weekly Bar Chart ───────────────────────────────────
                    _buildBarChart(context, chartData, chartMax, highestDayCal, calorieTarget),
                    const SizedBox(height: 20),

                    // ─── Summary Grid 2×2 ───────────────────────────────────
                    GridView.count(
                      crossAxisCount: 2,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                      childAspectRatio: 1.3,
                      children: [
                        _buildStatCard(
                          context,
                          icon: Icons.local_fire_department_rounded,
                          iconColor: AppColors.primary,
                          iconBg: AppColors.primary.withValues(alpha: 0.08),
                          label: 'Rata-rata / Hari',
                          value: '${avgCal.round()} kcal',
                          sub: 'Target $calorieTarget kcal',
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.calendar_month_rounded,
                          iconColor: const Color(0xFF8B5CF6),
                          iconBg: const Color(0xFFF5F3FF),
                          label: 'Total Minggu Ini',
                          value: '${totalCalSum.round()} kcal',
                          sub: '$activeDays hari aktif',
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.arrow_upward_rounded,
                          iconColor: const Color(0xFFEF4444),
                          iconBg: const Color(0xFFFEF2F2),
                          label: 'Hari Tertinggi',
                          value: hasData ? '${highestDayCal.round()} kcal' : '-',
                          sub: hasData ? highestDayName : 'Belum ada data',
                        ),
                        _buildStatCard(
                          context,
                          icon: Icons.arrow_downward_rounded,
                          iconColor: const Color(0xFF0EA5E9),
                          iconBg: const Color(0xFFF0F9FF),
                          label: 'Hari Terendah',
                          value: hasData ? '${lowestDayCal.round()} kcal' : '-',
                          sub: hasData ? lowestDayName : 'Belum ada data',
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),

                    // ─── Macro Section label ────────────────────────────────
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF5F3FF),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.pie_chart_outline_rounded, size: 18, color: Color(0xFF8B5CF6)),
                        ),
                        const SizedBox(width: 10),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Rata-rata Makronutrisi',
                              style: textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.textDark,
                              ),
                            ),
                            Text(
                              'Rerata konsumsi harian minggu ini',
                              style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // ─── Macro Progress Cards ───────────────────────────────
                    _buildMacroProgressCard(
                      context,
                      label: 'Protein',
                      icon: Icons.fitness_center_rounded,
                      consumed: avgProtein,
                      target: proteinTarget.toDouble(),
                      barColor: AppColors.macroProtein,
                      iconColor: const Color(0xFFEF4444),
                      iconBg: const Color(0xFFFEF2F2),
                    ),
                    const SizedBox(height: 12),
                    _buildMacroProgressCard(
                      context,
                      label: 'Karbohidrat',
                      icon: Icons.cookie_outlined,
                      consumed: avgCarbs,
                      target: carbsTarget.toDouble(),
                      barColor: AppColors.macroCarbs,
                      iconColor: const Color(0xFF0EA5E9),
                      iconBg: const Color(0xFFF0F9FF),
                    ),
                    const SizedBox(height: 12),
                    _buildMacroProgressCard(
                      context,
                      label: 'Lemak',
                      icon: Icons.opacity_rounded,
                      consumed: avgFat,
                      target: fatTarget.toDouble(),
                      barColor: AppColors.macroFat,
                      iconColor: const Color(0xFFF59E0B),
                      iconBg: const Color(0xFFFFFBEB),
                    ),
                    const SizedBox(height: 24),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  // ─── Weekly Bar Chart ─────────────────────────────────────────────────────
  Widget _buildBarChart(BuildContext context, List<Map<String, dynamic>> chartData,
      double chartMax, double highestCal, int calorieTarget) {
    final textTheme = Theme.of(context).textTheme;
    final double targetLineRatio = chartMax > 0 ? (calorieTarget / chartMax).clamp(0.0, 1.0) : 0;
    const double barAreaHeight = 130.0;
    final double targetLineBottom = targetLineRatio * barAreaHeight + 22; // +22 for label row

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Kalori Harian',
                style: textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800, color: AppColors.textDark),
              ),
              if (calorieTarget > 0)
                Row(
                  children: [
                    Container(width: 12, height: 2, color: AppColors.primary.withValues(alpha: 0.4)),
                    const SizedBox(width: 4),
                    Text(
                      'Target $calorieTarget kcal',
                      style: textTheme.bodySmall?.copyWith(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
            ],
          ),
          const SizedBox(height: 20),

          // Chart area with dashed line overlay
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              // Dashed target line
              if (calorieTarget > 0)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: targetLineBottom,
                  child: CustomPaint(
                    size: const Size(double.infinity, 1),
                    painter: DashLinePainter(color: AppColors.primary.withValues(alpha: 0.35)),
                  ),
                ),
              // Bars row
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: chartData.map((item) {
                  final double cals = item['calories'];
                  final String label = item['label'];
                  final bool isHighest = cals == highestCal && cals > 0;
                  final bool isToday = (item['date'] as DateTime).day == DateTime.now().day &&
                      (item['date'] as DateTime).month == DateTime.now().month;
                  final double barH = chartMax > 0
                      ? (barAreaHeight * (cals / chartMax)).clamp(4.0, barAreaHeight)
                      : 4.0;

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Value label above bar
                      Text(
                        cals > 0 ? '${(cals / 1000).toStringAsFixed(1)}k' : '',
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 9,
                          fontWeight: isHighest ? FontWeight.bold : FontWeight.w500,
                          color: isHighest ? AppColors.primary : AppColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Bar background + fill
                      Container(
                        width: 24,
                        height: barAreaHeight,
                        alignment: Alignment.bottomCenter,
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 500),
                          curve: Curves.easeOut,
                          width: 24,
                          height: barH,
                          decoration: BoxDecoration(
                            color: cals == 0
                                ? const Color(0xFFCBD5E1)
                                : isHighest
                                    ? AppColors.primary
                                    : AppColors.primary.withValues(alpha: 0.45),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Day label
                      Text(
                        label,
                        style: textTheme.bodySmall?.copyWith(
                          fontSize: 11,
                          fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                          color: isToday ? AppColors.primary : AppColors.textDark,
                        ),
                      ),
                      // Today dot
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.only(top: 2),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isToday ? AppColors.primary : Colors.transparent,
                        ),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Summary Stat Card (used in 2×2 grid) ────────────────────────────────
  Widget _buildStatCard(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required Color iconBg,
    required String label,
    required String value,
    required String sub,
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
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                  fontSize: 10,
                ),
              ),
              Text(
                sub,
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 10,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── Macro Progress Card ──────────────────────────────────────────────────
  Widget _buildMacroProgressCard(
    BuildContext context, {
    required String label,
    required IconData icon,
    required double consumed,
    required double target,
    required Color barColor,
    required Color iconColor,
    required Color iconBg,
  }) {
    final textTheme = Theme.of(context).textTheme;
    final double ratio = target > 0 ? (consumed / target).clamp(0.0, 1.0) : 0.0;
    final int pct = (ratio * 100).round();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          // Icon circle
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
            child: Icon(icon, size: 20, color: iconColor),
          ),
          const SizedBox(width: 14),
          // Progress bar + labels
          Expanded(
            child: Column(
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
                    Row(
                      children: [
                        Text(
                          '${consumed.toStringAsFixed(0)}g',
                          style: textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                          ),
                        ),
                        Text(
                          ' / ${target.toStringAsFixed(0)}g',
                          style: textTheme.bodySmall?.copyWith(color: AppColors.textMuted),
                        ),
                      ],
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
                const SizedBox(height: 6),
                Text(
                  '$pct% dari target harian rata-rata',
                  style: textTheme.bodySmall?.copyWith(
                    color: pct >= 100 ? barColor : AppColors.textMuted,
                    fontSize: 10,
                    fontWeight: pct >= 100 ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Dashed Line Painter ──────────────────────────────────────────────────────
class DashLinePainter extends CustomPainter {
  final Color color;
  DashLinePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    const double dashW = 5, dashGap = 4;
    double x = 0;
    while (x < size.width) {
      canvas.drawLine(Offset(x, 0), Offset(x + dashW, 0), paint);
      x += dashW + dashGap;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

