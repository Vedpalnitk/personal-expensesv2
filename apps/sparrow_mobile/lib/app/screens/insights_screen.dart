// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/chart_widgets.dart';
import '../widgets/glass_panel.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final CurrencyUnit selectedCurrency;
  final ValueChanged<CurrencyUnit> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const GlassPanel(
          tone: GlassPanelTone.sunset,
          title: 'Cashflow bridge',
          subtitle: 'Cashflow · Mar-26',
          child: CashflowBridgeChart(),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.cobalt,
          title: 'Investment mix',
          subtitle: 'Allocation · Mar-26',
          child: Column(
            children: [
              const AllocationPieChart(slices: SparrowDemoData.investmentMix),
              const SizedBox(height: 12),
              ...SparrowDemoData.investmentMix.map(
                (slice) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: [
                      Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: slice.color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          slice.label,
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(color: SparrowColors.foreground),
                        ),
                      ),
                      Text(
                        '${slice.value.toStringAsFixed(0)}%',
                        style: SparrowTextStyles.amountCompact(context),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const GlassPanel(
          tone: GlassPanelTone.aurora,
          title: 'Budget vs spend',
          subtitle: 'Last 6 months',
          child: BudgetComparisonChart(rows: SparrowDemoData.budgetRows),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Moneyflow',
          subtitle: 'Sankey view of monthly cash flow',
          child: Column(
            children: [
              Row(
                children: const [
                  Expanded(
                    child: _InsightStat(
                      label: 'Total inflow',
                      value: '\$9,500.00',
                      accent: SparrowColors.emerald,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _InsightStat(
                      label: 'Total outflow',
                      value: '\$700.00',
                      accent: SparrowColors.rose,
                    ),
                  ),
                  SizedBox(width: 12),
                  Expanded(
                    child: _InsightStat(
                      label: 'Net',
                      value: '\$8,800.00',
                      accent: SparrowColors.cyan,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withOpacity(0.08)),
                ),
                child: Column(
                  children: SparrowDemoData.flowRows
                      .map(
                        (row) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${row.from} → ${row.to}',
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        color: SparrowColors.foreground,
                                      ),
                                ),
                              ),
                              Text(
                                row.amountLabel,
                                style: SparrowTextStyles.amountCompact(
                                  context,
                                  color: SparrowColors.cyan,
                                ),
                              ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: const [
            Expanded(
              child: GlassPanel(
                tone: GlassPanelTone.graphite,
                title: 'Cash runway',
                subtitle: 'Months of coverage',
                child: _InsightMini(
                  value: '21.2 mo',
                  detail: 'Based on \$1,386.84 average spend.',
                ),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: GlassPanel(
                tone: GlassPanelTone.rose,
                title: 'Category spike',
                subtitle: 'Largest MoM increase',
                child: _InsightMini(
                  value: 'None',
                  detail: 'No month-over-month spikes yet.',
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _InsightStat extends StatelessWidget {
  const _InsightStat({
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
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SparrowTextStyles.caption(context)),
          const SizedBox(height: 10),
          Text(
            value,
            style: SparrowTextStyles.amountTitle(context, color: accent),
          ),
        ],
      ),
    );
  }
}

class _InsightMini extends StatelessWidget {
  const _InsightMini({required this.value, required this.detail});

  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: SparrowTextStyles.amountTitle(context)),
        const SizedBox(height: 8),
        Text(detail, style: SparrowTextStyles.supporting(context)),
      ],
    );
  }
}
