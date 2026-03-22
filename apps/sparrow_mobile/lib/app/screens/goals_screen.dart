// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/glass_panel.dart';

class GoalsScreen extends StatelessWidget {
  const GoalsScreen({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final CurrencyUnit selectedCurrency;
  final ValueChanged<CurrencyUnit> onCurrencyChanged;

  @override
  Widget build(BuildContext context) {
    final GoalItemData goal = SparrowDemoData.goals.first;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GlassPanel(
          tone: GlassPanelTone.aurora,
          title: 'Goals overview',
          subtitle: 'Funding, progress, and pipeline at a glance',
          child: Row(
            children: [
              Expanded(
                child: _OverviewMetric(
                  label: 'Overall funding',
                  value: goal.savedLabel,
                  detail: 'Target ${goal.targetLabel}',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverviewMetric(
                  label: 'Average progress',
                  value: '13%',
                  detail: '0 achieved · 1 in progress',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _OverviewMetric(
                  label: 'Pipeline',
                  value: '1',
                  detail: '0 upcoming · 1 active',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.midnight,
          title: 'Goals',
          subtitle: 'Active goals and milestones',
          trailing: FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.14),
              foregroundColor: SparrowColors.foreground,
            ),
            onPressed: () {},
            child: const Text('Add goal'),
          ),
          child: Column(
            children: [
              Row(
                children: const [
                  Expanded(child: _FilterPill(label: 'Goal status · All')),
                  SizedBox(width: 10),
                  Expanded(child: _FilterPill(label: 'Goal type · Other')),
                ],
              ),
              const SizedBox(height: 14),
              _GoalCard(goal: goal),
            ],
          ),
        ),
      ],
    );
  }
}

class _OverviewMetric extends StatelessWidget {
  const _OverviewMetric({
    required this.label,
    required this.value,
    required this.detail,
  });

  final String label;
  final String value;
  final String detail;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SparrowTextStyles.caption(context)),
          const SizedBox(height: 10),
          Text(value, style: SparrowTextStyles.amountTitle(context)),
          const SizedBox(height: 6),
          Text(detail, style: SparrowTextStyles.supporting(context)),
        ],
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  const _FilterPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SparrowColors.border),
      ),
      child: Text(
        label,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: SparrowColors.foreground,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _GoalCard extends StatelessWidget {
  const _GoalCard({required this.goal});

  final GoalItemData goal;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: SparrowColors.foreground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      goal.type,
                      style: SparrowTextStyles.supporting(context),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  goal.status,
                  style: SparrowTextStyles.pillLabel(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: goal.progress,
              minHeight: 12,
              backgroundColor: Colors.white.withOpacity(0.08),
              valueColor: const AlwaysStoppedAnimation<Color>(
                SparrowColors.cyan,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '${goal.savedLabel} saved · ${goal.targetLabel} target',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SparrowColors.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _GoalMeta(
                  label: 'Remaining',
                  value: goal.remainingLabel,
                ),
              ),
              Expanded(
                child: _GoalMeta(label: 'Priority', value: goal.priority),
              ),
              Expanded(
                child: _GoalMeta(
                  label: 'Progress',
                  value: '${(goal.progress * 100).round()}%',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _GoalMeta extends StatelessWidget {
  const _GoalMeta({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SparrowTextStyles.caption(context)),
        const SizedBox(height: 6),
        Text(
          value,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
            color: SparrowColors.foreground,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}
