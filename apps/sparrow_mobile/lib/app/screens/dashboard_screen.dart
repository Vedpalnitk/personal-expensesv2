// ignore_for_file: deprecated_member_use

import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/chart_widgets.dart';
import '../widgets/currency_toggle.dart';
import '../widgets/glass_panel.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final CurrencyUnit selectedCurrency;
  final ValueChanged<CurrencyUnit> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final CurrencySummary selectedSummary =
        SparrowDemoData.netWorth[selectedCurrency]!;
    final String currencyCode = selectedCurrency.name.toUpperCase();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GlassPanel(
          tone: GlassPanelTone.cobalt,
          title: 'Overall net worth',
          subtitle: 'Multi-currency snapshot',
          trailing: CurrencyToggle(
            value: selectedCurrency,
            onChanged: onCurrencyChanged,
          ),
          child: _CurrencyMetricCard(summary: selectedSummary),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Quick actions',
          subtitle:
              'Start the same add and import flows used in the web portal',
          child: SizedBox(
            height: 42,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _dashboardActions.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final _DashboardAction action = _dashboardActions[index];
                return _DashboardQuickActionChip(
                  action: action,
                  onTap: () => _showDashboardActionPreview(
                    context,
                    action,
                    currencyCode,
                  ),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Setup checklist',
          subtitle: 'Complete 1/3 steps to finish setup',
          trailing: TextButton(onPressed: () {}, child: const Text('Dismiss')),
          child: Column(
            children: const [
              _ChecklistRow(
                title: 'Confirm currencies',
                detail: 'Pick a primary currency and optional secondary.',
                complete: false,
              ),
              SizedBox(height: 10),
              _ChecklistRow(
                title: 'Add your first account',
                detail: 'Track balances for cash, cards, or investments.',
                complete: true,
              ),
              SizedBox(height: 10),
              _ChecklistRow(
                title: 'Import a statement',
                detail: 'Optional. Upload CSV/PDF to auto-fill entries.',
                complete: false,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.midnight,
          title: 'Smart Insights',
          subtitle: 'Highlights from your spending history',
          trailing: FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.14),
              foregroundColor: SparrowColors.foreground,
            ),
            onPressed: () {},
            child: const Text('Generate'),
          ),
          child: Column(
            children: SparrowDemoData.insights
                .map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _InsightTile(item: item),
                  ),
                )
                .toList(),
          ),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.cobalt,
          title: 'Income vs expenses',
          subtitle: 'Monthly comparison',
          child: const IncomeExpenseChart(
            points: SparrowDemoData.incomeVsExpense,
          ),
        ),
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: GlassPanel(
                tone: GlassPanelTone.rose,
                title: 'Goals progress',
                subtitle: 'Latest milestones across goals',
                child: const _GoalsSnapshot(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: GlassPanel(
                tone: GlassPanelTone.graphite,
                title: 'Moneyflow',
                subtitle: 'See where cash is moving',
                child: const _MoneyflowSummary(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Recent transactions',
          subtitle: 'Latest ledger entries',
          child: Column(
            children: SparrowDemoData.ledgerRows
                .take(4)
                .map((row) => _LedgerListTile(row: row))
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({
    required this.title,
    required this.detail,
    required this.complete,
  });

  final String title;
  final String detail;
  final bool complete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Icon(
            complete ? LucideIcons.circle_check : LucideIcons.circle,
            color: complete ? SparrowColors.emerald : SparrowColors.textMuted,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: SparrowColors.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(detail, style: SparrowTextStyles.supporting(context)),
              ],
            ),
          ),
          if (complete)
            Text(
              'Done',
              style: SparrowTextStyles.pillLabel(
                context,
                color: SparrowColors.emerald,
              ),
            ),
        ],
      ),
    );
  }
}

class _CurrencyMetricCard extends StatelessWidget {
  const _CurrencyMetricCard({required this.summary});

  final CurrencySummary summary;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.10)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                summary.label,
                style: SparrowTextStyles.eyebrow(
                  context,
                  color: SparrowColors.foreground,
                ),
              ),
              const Spacer(),
              Text(
                summary.momDeltaLabel,
                style: SparrowTextStyles.pillLabel(
                  context,
                  color: summary.momDeltaPositive
                      ? SparrowColors.emerald
                      : SparrowColors.rose,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(summary.amount, style: SparrowTextStyles.amountDisplay(context)),
          const SizedBox(height: 4),
          Text(summary.cashLabel, style: SparrowTextStyles.supporting(context)),
          const SizedBox(height: 10),
          NetWorthSparkline(
            values: summary.trendValues,
            labels: summary.trendLabels,
            currencyCode: summary.label,
          ),
        ],
      ),
    );
  }
}

class _InsightTile extends StatelessWidget {
  const _InsightTile({required this.item});

  final InsightItem item;

  @override
  Widget build(BuildContext context) {
    final Color toneColor = switch (item.tone) {
      InsightTone.info => SparrowColors.cyan,
      InsightTone.positive => SparrowColors.emerald,
      InsightTone.warning => SparrowColors.amber,
    };

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 10,
            height: 10,
            margin: const EdgeInsets.only(top: 5),
            decoration: BoxDecoration(
              color: toneColor,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(color: toneColor.withOpacity(0.5), blurRadius: 10),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: SparrowColors.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.detail, style: SparrowTextStyles.supporting(context)),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            item.metric,
            style: SparrowTextStyles.amountCompact(context, color: toneColor),
          ),
        ],
      ),
    );
  }
}

class _GoalsSnapshot extends StatelessWidget {
  const _GoalsSnapshot();

  @override
  Widget build(BuildContext context) {
    final GoalItemData goal = SparrowDemoData.goals.first;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          goal.title,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            color: SparrowColors.foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '${goal.savedLabel} saved · ${goal.targetLabel} target',
          style: SparrowTextStyles.supporting(context),
        ),
        const SizedBox(height: 14),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: goal.progress,
            minHeight: 12,
            backgroundColor: Colors.white.withOpacity(0.08),
            valueColor: const AlwaysStoppedAnimation<Color>(SparrowColors.cyan),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          '${(goal.progress * 100).round()}% funded',
          style: SparrowTextStyles.eyebrow(
            context,
            color: SparrowColors.foreground,
          ),
        ),
      ],
    );
  }
}

class _MoneyflowSummary extends StatelessWidget {
  const _MoneyflowSummary();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('-\$700.00 MTD', style: SparrowTextStyles.amountTitle(context)),
        const SizedBox(height: 8),
        Text(
          'Open the Sankey to trace sources and uses.',
          style: SparrowTextStyles.supporting(context),
        ),
        const SizedBox(height: 14),
        ...SparrowDemoData.flowRows
            .take(3)
            .map(
              (row) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${row.from} → ${row.to}',
                        style: SparrowTextStyles.supporting(
                          context,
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
            ),
      ],
    );
  }
}

class _LedgerListTile extends StatelessWidget {
  const _LedgerListTile({required this.row});

  final LedgerRowData row;

  @override
  Widget build(BuildContext context) {
    final Color tone = switch (row.kind) {
      LedgerKind.expense => SparrowColors.rose,
      LedgerKind.income => SparrowColors.emerald,
      LedgerKind.investment => SparrowColors.cyan,
      LedgerKind.transfer => SparrowColors.indigo,
    };

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  row.title,
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(
                    color: SparrowColors.foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${row.category} · ${row.dateLabel}',
                  style: SparrowTextStyles.supporting(context),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            row.amountLabel,
            style: SparrowTextStyles.amountCompact(context, color: tone),
          ),
        ],
      ),
    );
  }
}

class _DashboardQuickActionChip extends StatelessWidget {
  const _DashboardQuickActionChip({required this.action, required this.onTap});

  final _DashboardAction action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.08),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: SparrowColors.border),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(action.icon, size: 14, color: SparrowColors.foreground),
            const SizedBox(width: 8),
            Text(
              action.label,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                color: SparrowColors.foreground,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardPreviewSheet extends StatelessWidget {
  const _DashboardPreviewSheet({required this.preview});

  final _DashboardActionPreview preview;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(5, 12, 30, 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 44,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                preview.title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                preview.subtitle,
                style: SparrowTextStyles.supporting(context),
              ),
              const SizedBox(height: 16),
              ...preview.fields.map(
                (field) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _DashboardPreviewFieldTile(field: field),
                ),
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white.withOpacity(0.12),
                    foregroundColor: SparrowColors.foreground,
                  ),
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(preview.ctaLabel),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DashboardPreviewFieldTile extends StatelessWidget {
  const _DashboardPreviewFieldTile({required this.field});

  final _DashboardPreviewField field;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.06)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(field.label, style: SparrowTextStyles.caption(context)),
          const SizedBox(height: 6),
          Text(
            field.value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: SparrowColors.foreground),
          ),
        ],
      ),
    );
  }
}

enum _DashboardAction {
  expense('+ Expense', LucideIcons.clipboard_list),
  income('+ Income', LucideIcons.piggy_bank),
  investment('+ Investment', LucideIcons.trending_up),
  transfer('+ Transfer', LucideIcons.arrow_left_right),
  remittance('+ Remittance', LucideIcons.arrow_left_right),
  ingestion('Ingestion', LucideIcons.file_up);

  const _DashboardAction(this.label, this.icon);

  final String label;
  final IconData icon;
}

class _DashboardActionPreview {
  const _DashboardActionPreview({
    required this.title,
    required this.subtitle,
    required this.ctaLabel,
    required this.fields,
  });

  final String title;
  final String subtitle;
  final String ctaLabel;
  final List<_DashboardPreviewField> fields;
}

class _DashboardPreviewField {
  const _DashboardPreviewField({required this.label, required this.value});

  final String label;
  final String value;
}

const List<_DashboardAction> _dashboardActions = _DashboardAction.values;

Future<void> _showDashboardActionPreview(
  BuildContext context,
  _DashboardAction action,
  String currencyCode,
) {
  final _DashboardActionPreview preview = switch (action) {
    _DashboardAction.expense => _DashboardActionPreview(
      title: 'New expense',
      subtitle: 'Log a personal cost',
      ctaLabel: 'Add expense',
      fields: [
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
        const _DashboardPreviewField(label: 'Date', value: '2026-03-14'),
        const _DashboardPreviewField(label: 'Group', value: 'Transport'),
        const _DashboardPreviewField(
          label: 'Sub-group',
          value: 'Car insurance',
        ),
        const _DashboardPreviewField(label: 'Amount', value: '700.00'),
        _DashboardPreviewField(
          label: 'Account',
          value: 'Chase Checking · $currencyCode',
        ),
        const _DashboardPreviewField(
          label: 'Description',
          value: 'Transport · Car insurance',
        ),
        const _DashboardPreviewField(label: 'Notes', value: 'Optional details'),
      ],
    ),
    _DashboardAction.income => _DashboardActionPreview(
      title: 'New income',
      subtitle: 'Capture salary or other incoming funds',
      ctaLabel: 'Add income',
      fields: [
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
        const _DashboardPreviewField(label: 'Date', value: '2026-03-14'),
        const _DashboardPreviewField(label: 'Category', value: 'Salary'),
        const _DashboardPreviewField(label: 'Amount', value: '10,500.00'),
        _DashboardPreviewField(
          label: 'Account',
          value: 'Chase Checking · $currencyCode',
        ),
        const _DashboardPreviewField(
          label: 'Description',
          value: 'Payroll deposit',
        ),
      ],
    ),
    _DashboardAction.investment => _DashboardActionPreview(
      title: 'New investment',
      subtitle: 'Track contributions into investment accounts',
      ctaLabel: 'Add investment',
      fields: [
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
        const _DashboardPreviewField(label: 'Date', value: '2026-03-14'),
        const _DashboardPreviewField(label: 'Category', value: 'Investment'),
        const _DashboardPreviewField(label: 'Amount', value: '2,500.00'),
        _DashboardPreviewField(
          label: 'Account',
          value: 'Chase Checking · $currencyCode',
        ),
      ],
    ),
    _DashboardAction.transfer => _DashboardActionPreview(
      title: 'New transfer',
      subtitle: 'Move funds between tracked accounts',
      ctaLabel: 'Add transfer',
      fields: [
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
        const _DashboardPreviewField(label: 'Date', value: '2026-03-14'),
        const _DashboardPreviewField(
          label: 'From account',
          value: 'Chase Checking',
        ),
        const _DashboardPreviewField(
          label: 'To account',
          value: 'ICICI Savings',
        ),
        const _DashboardPreviewField(label: 'Amount', value: '1,200.00'),
      ],
    ),
    _DashboardAction.remittance => _DashboardActionPreview(
      title: 'New remittance',
      subtitle: 'Track outbound family or overseas transfers',
      ctaLabel: 'Add remittance',
      fields: [
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
        const _DashboardPreviewField(label: 'Date', value: '2026-03-14'),
        const _DashboardPreviewField(
          label: 'Source account',
          value: 'Chase Checking',
        ),
        const _DashboardPreviewField(
          label: 'Destination',
          value: 'Family transfer',
        ),
        const _DashboardPreviewField(label: 'Amount', value: '900.00'),
      ],
    ),
    _DashboardAction.ingestion => _DashboardActionPreview(
      title: 'Ingestion',
      subtitle: 'Import transactions from statements or pasted content',
      ctaLabel: 'Start ingestion',
      fields: [
        const _DashboardPreviewField(
          label: 'Source type',
          value: 'CSV / PDF / Text / OFX',
        ),
        const _DashboardPreviewField(
          label: 'Content',
          value: 'Upload file or paste raw statement text',
        ),
        _DashboardPreviewField(
          label: 'Account',
          value: 'Chase Checking · $currencyCode',
        ),
        _DashboardPreviewField(label: 'Currency', value: currencyCode),
      ],
    ),
  };

  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => _DashboardPreviewSheet(preview: preview),
  );
}
