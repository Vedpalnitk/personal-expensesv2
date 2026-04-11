import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';

class MoneyflowBreakdown extends StatelessWidget {
  const MoneyflowBreakdown({super.key});

  @override
  Widget build(BuildContext context) {
    final List<FlowRowData> inboundRows = SparrowDemoData.flowRows
        .where((row) => row.to == 'Pool')
        .toList();
    final List<FlowRowData> poolRows =
        SparrowDemoData.flowRows.where((row) => row.from == 'Pool').toList()
          ..sort((a, b) => b.amount.compareTo(a.amount));
    final FlowRowData reserveRow = poolRows.firstWhere(
      (row) => row.to == 'Reserve cash',
      orElse: () => const FlowRowData(
        from: 'Pool',
        to: 'Reserve cash',
        amount: 0,
        amountLabel: '\$0',
      ),
    );
    final double inflow = inboundRows.fold(0, (sum, row) => sum + row.amount);
    final double reserve = reserveRow.amount;
    final double allocated = poolRows
        .where((row) => row.to != reserveRow.to)
        .fold(0, (sum, row) => sum + row.amount);
    final double totalPool = poolRows.fold(0, (sum, row) => sum + row.amount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MoneyflowKpi(
              label: 'Inflow',
              value: _formatMoneyflowAmount(inflow),
              accent: SparrowColors.emerald,
            ),
            _MoneyflowKpi(
              label: 'Outflow',
              value: _formatMoneyflowAmount(allocated),
              accent: SparrowColors.rose,
            ),
            _MoneyflowKpi(
              label: 'Reserve',
              value: _formatMoneyflowAmount(reserve),
              accent: SparrowColors.cyan,
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          'Salary enters the pool, then moves into expenses, savings goals, and reserve cash for the month.',
          style: SparrowTextStyles.supporting(
            context,
            color: SparrowColors.textMuted.withValues(alpha: 0.92),
            weight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 16),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color.fromRGBO(6, 20, 42, 0.28),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Pool allocation',
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A phone-first split view instead of a cramped Sankey.',
                style: SparrowTextStyles.supporting(
                  context,
                  color: SparrowColors.textMuted.withValues(alpha: 0.90),
                  weight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 14),
              _MoneyflowAllocationBar(rows: poolRows, total: totalPool),
              const SizedBox(height: 14),
              ...poolRows.map(
                (row) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _MoneyflowBreakdownRow(
                    label: row.to,
                    amountLabel: row.amountLabel,
                    percentage: totalPool == 0 ? 0 : row.amount / totalPool,
                    accent: _moneyflowDestinationColor(row.to),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'Net available after planned outflows: \$${reserve.toStringAsFixed(0)}',
          style: SparrowTextStyles.caption(
            context,
            color: SparrowColors.emerald,
            weight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _MoneyflowKpi extends StatelessWidget {
  const _MoneyflowKpi({
    required this.label,
    required this.value,
    required this.accent,
  });

  final String label;
  final String value;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 108,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color.fromRGBO(6, 20, 42, 0.20),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SparrowTextStyles.caption(context, color: accent)),
          const SizedBox(height: 8),
          Text(
            value,
            style: SparrowTextStyles.amountCompact(
              context,
              color: SparrowColors.foreground,
            ),
          ),
        ],
      ),
    );
  }
}

class _MoneyflowAllocationBar extends StatelessWidget {
  const _MoneyflowAllocationBar({required this.rows, required this.total});

  final List<FlowRowData> rows;
  final double total;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 18,
      decoration: BoxDecoration(
        color: const Color.fromRGBO(6, 20, 42, 0.22),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: rows
            .map(
              (row) => Expanded(
                flex: total == 0
                    ? 1
                    : (row.amount * 100).round().clamp(1, 1000),
                child: Container(color: _moneyflowDestinationColor(row.to)),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _MoneyflowBreakdownRow extends StatelessWidget {
  const _MoneyflowBreakdownRow({
    required this.label,
    required this.amountLabel,
    required this.percentage,
    required this.accent,
  });

  final String label;
  final String amountLabel;
  final double percentage;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final String percentLabel = '${(percentage * 100).toStringAsFixed(0)}%';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Text(
              amountLabel,
              style: SparrowTextStyles.amountCompact(
                context,
                color: SparrowColors.foreground,
              ),
            ),
            const SizedBox(width: 10),
            Text(
              percentLabel,
              style: SparrowTextStyles.caption(
                context,
                color: accent.withValues(alpha: 0.92),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Container(
          height: 10,
          decoration: BoxDecoration(
            color: const Color.fromRGBO(6, 20, 42, 0.20),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: FractionallySizedBox(
              widthFactor: percentage.clamp(0, 1),
              child: Container(
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

Color _moneyflowDestinationColor(String destination) {
  switch (destination) {
    case 'Reserve cash':
      return SparrowColors.cyan;
    case 'Housing':
      return const Color(0xFF38BDF8);
    case 'Car insurance':
      return SparrowColors.amber;
    case 'Savings goals':
      return SparrowColors.indigo;
  }
  return SparrowColors.emerald;
}

String _formatMoneyflowAmount(double amount) {
  return '\$${amount.toStringAsFixed(0)}';
}
