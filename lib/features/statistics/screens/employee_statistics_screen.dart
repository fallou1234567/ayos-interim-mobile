
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_colors.dart';
import '../../home/providers/home_provider.dart';
import '../models/employee_statistics_model.dart';

class EmployeeStatisticsScreen extends StatefulWidget {
  const EmployeeStatisticsScreen({super.key});

  @override
  State<EmployeeStatisticsScreen> createState() =>
      _EmployeeStatisticsScreenState();
}

class _EmployeeStatisticsScreenState
    extends State<EmployeeStatisticsScreen> {
  static const periods = {
    'day': 'Jour',
    'week': 'Semaine',
    'month': 'Mois',
    'year': 'Année',
  };

  String _hours(double value) => '${value.toStringAsFixed(2)} h';

  String _dateLabel(String value) {
    if (value.isEmpty) return 'Non renseignée';

    try {
      return DateFormat('dd/MM/yyyy').format(DateTime.parse(value));
    } catch (_) {
      return value;
    }
  }

  Future<void> _selectDate(
    BuildContext context,
    HomeProvider provider,
  ) async {
    final selected = await showDatePicker(
      context: context,
      initialDate: provider.statisticsReferenceDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      locale: const Locale('fr', 'FR'),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
              primary: AppColors.navy,
            ),
          ),
          child: child!,
        );
      },
    );

    if (selected != null) {
      await provider.loadStatistics(referenceDate: selected);
    }
  }

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final provider = context.read<HomeProvider>();

      if (provider.statistics == null) {
        provider.loadStatistics();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<HomeProvider>();
    final statistics = provider.statistics;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        foregroundColor: AppColors.navy,
        title: const Text(
          'Mes statistiques',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: provider.loadStatistics,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 30),
          children: [
            _buildFilters(provider),
            const SizedBox(height: 20),

            if (provider.isStatisticsLoading && statistics == null)
              const Padding(
                padding: EdgeInsets.all(40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (provider.statisticsError != null &&
                statistics == null)
              _buildError(provider)
            else if (statistics != null) ...[
              _buildPeriodInfo(statistics.period),
              const SizedBox(height: 18),
              _buildTotals(statistics.totals),
              const SizedBox(height: 24),
              _buildHotelSection(statistics.byHotel),
              const SizedBox(height: 24),
              _buildRoleSection(statistics.byRole),
              if (provider.isStatisticsLoading)
                const Padding(
                  padding: EdgeInsets.only(top: 12),
                  child: LinearProgressIndicator(),
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFilters(HomeProvider provider) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PÉRIODE',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: periods.entries.map((entry) {
            final selected = provider.statisticsPeriod == entry.key;

            return ChoiceChip(
              label: Text(entry.value),
              selected: selected,
              selectedColor: AppColors.navy,
              backgroundColor: AppColors.white,
              labelStyle: TextStyle(
                color: selected ? Colors.white : AppColors.navy,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
              side: BorderSide(
                color: selected ? AppColors.navy : AppColors.border,
              ),
              onSelected: (_) {
                provider.loadStatistics(period: entry.key);
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 14),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _selectDate(context, provider),
          child: Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: AppColors.orange,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Date de référence',
                        style: TextStyle(
                          fontSize: 10,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        DateFormat('dd/MM/yyyy').format(
                          provider.statisticsReferenceDate,
                        ),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.edit_calendar_outlined,
                  color: AppColors.textSecondary,
                  size: 19,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPeriodInfo(StatisticsPeriod period) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lightBlue,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Période analysée',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${_dateLabel(period.startDate)} au ${_dateLabel(period.endDate)}',
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.navy,
            ),
          ),
          if (period.comparison.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              period.comparison,
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTotals(StatisticsTotals totals) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'RÉSUMÉ DES HEURES',
          style: TextStyle(
            fontSize: 10,
            letterSpacing: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        _totalRow('Heures proposées', totals.proposedHours),
        _totalRow('Heures acceptées', totals.acceptedHours),
        _totalRow('Heures travaillées', totals.workedHours),
        _totalRow('Heures régularisées', totals.regularizedHours),
        _totalRow('Heures validées', totals.validatedHours),
        _totalRow('Heures inconnues', totals.unknownHours),
        _totalRow(
          'Anciennes validations',
          totals.legacyValidations.toDouble(),
          suffix: '',
        ),
      ],
    );
  }

  Widget _totalRow(
    String label,
    double value, {
    String suffix = ' h',
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(
        horizontal: 13,
        vertical: 14,
      ),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          Text(
            '${value.toStringAsFixed(2)}$suffix',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHotelSection(List<HotelStatistics> hotels) {
    return _buildBreakdown(
      title: 'PAR ÉTABLISSEMENT',
      emptyMessage: 'Aucun établissement pour cette période.',
      children: hotels.map((hotel) {
        return _breakdownCard(
          title: hotel.hotel,
          subtitle:
              'Proposées : ${_hours(hotel.totals.proposedHours)}'
              '  •  Travaillées : ${_hours(hotel.totals.workedHours)}',
          accepted: hotel.totals.acceptedHours,
          validated: hotel.totals.validatedHours,
        );
      }).toList(),
    );
  }

  Widget _buildRoleSection(List<RoleStatistics> roles) {
    return _buildBreakdown(
      title: 'PAR POSTE',
      emptyMessage: 'Aucun poste pour cette période.',
      children: roles.map((role) {
        return _breakdownCard(
          title: role.role,
          subtitle:
              'Proposées : ${_hours(role.totals.proposedHours)}'
              '  •  Travaillées : ${_hours(role.totals.workedHours)}',
          accepted: role.totals.acceptedHours,
          validated: role.totals.validatedHours,
        );
      }).toList(),
    );
  }

  Widget _buildBreakdown({
    required String title,
    required String emptyMessage,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 10,
            letterSpacing: 1.3,
            fontWeight: FontWeight.w700,
            color: AppColors.navy,
          ),
        ),
        const SizedBox(height: 12),
        if (children.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              emptyMessage,
              style: const TextStyle(
                fontSize: 13,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          ...children,
      ],
    );
  }

  Widget _breakdownCard({
    required String title,
    required String subtitle,
    required double accepted,
    required double validated,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.navy,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: const TextStyle(
              fontSize: 10,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Acceptées : ${_hours(accepted)}',
                  style: const TextStyle(
                    fontSize: 10,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                'Validées : ${_hours(validated)}',
                style: const TextStyle(
                  fontSize: 10,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildError(HomeProvider provider) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: AppColors.red,
            size: 30,
          ),
          const SizedBox(height: 8),
          Text(
            provider.statisticsError ?? 'Erreur inconnue.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: AppColors.red,
            ),
          ),
          TextButton.icon(
            onPressed: () => provider.loadStatistics(),
            icon: const Icon(Icons.refresh),
            label: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}
