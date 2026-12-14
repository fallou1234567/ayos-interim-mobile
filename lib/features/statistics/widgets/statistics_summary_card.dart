
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/providers/home_provider.dart';
import '../screens/employee_statistics_screen.dart';

class StatisticsSummaryCard extends StatelessWidget {
  const StatisticsSummaryCard({super.key});

  String _hours(double value) => '${value.toStringAsFixed(2)} h';

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HomeProvider>();
    final statistics = provider.statistics;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'MES STATISTIQUES',
                  style: TextStyle(
                    fontSize: 10,
                    letterSpacing: 1.4,
                    fontWeight: FontWeight.w700,
                    color: AppColors.navy,
                  ),
                ),
              ),
              const Icon(
                Icons.analytics_outlined,
                color: AppColors.orange,
                size: 20,
              ),
            ],
          ),
          const SizedBox(height: 14),

          if (provider.isStatisticsLoading && statistics == null)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: CircularProgressIndicator(),
              ),
            )
          else if (provider.statisticsError != null &&
              statistics == null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  provider.statisticsError!,
                  style: const TextStyle(
                    color: AppColors.red,
                    fontSize: 13,
                  ),
                ),
                TextButton.icon(
                  onPressed: () => provider.loadStatistics(),
                  icon: const Icon(Icons.refresh, size: 16),
                  label: const Text('Réessayer'),
                ),
              ],
            )
          else if (statistics != null) ...[
            Row(
              children: [
                Expanded(
                  child: _StatItem(
                    label: 'Heures proposées',
                    value: _hours(statistics.totals.proposedHours),
                    icon: Icons.assignment_outlined,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatItem(
                    label: 'Heures acceptées',
                    value: _hours(statistics.totals.acceptedHours),
                    icon: Icons.check_circle_outline,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _StatItem(
                    label: 'Heures travaillées',
                    value: _hours(statistics.totals.workedHours),
                    icon: Icons.access_time,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatItem(
                    label: 'Heures validées',
                    value: _hours(statistics.totals.validatedHours),
                    icon: Icons.verified_outlined,
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 14),
          const Divider(height: 1),
          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: Text(
                  'Période : ${_periodLabel(provider.statisticsPeriod)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          const EmployeeStatisticsScreen(),
                    ),
                  );
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Voir plus',
                      style: TextStyle(
                        color: AppColors.orange,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward,
                      size: 15,
                      color: AppColors.orange,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _periodLabel(String period) {
    switch (period) {
      case 'day':
        return 'Jour';
      case 'week':
        return 'Semaine';
      case 'year':
        return 'Année';
      default:
        return 'Mois';
    }
  }
}

class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.orange, size: 18),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.navy,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            maxLines: 2,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
