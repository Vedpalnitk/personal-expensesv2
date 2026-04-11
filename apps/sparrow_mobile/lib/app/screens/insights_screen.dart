// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/glass_panel.dart';
import '../widgets/moneyflow_breakdown.dart';

class InsightsScreen extends StatefulWidget {
  const InsightsScreen({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final CurrencyUnit selectedCurrency;
  final ValueChanged<CurrencyUnit> onCurrencyChanged;

  @override
  State<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends State<InsightsScreen> {
  bool _isGenerating = false;
  late DateTime _generatedAt;

  @override
  void initState() {
    super.initState();
    _generatedAt = DateTime.now();
  }

  Future<void> _refreshInsights() async {
    setState(() => _isGenerating = true);
    await Future<void>.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    setState(() {
      _generatedAt = DateTime.now();
      _isGenerating = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF112446),
        content: Text('Smart insights refreshed.'),
      ),
    );
  }

  void _showInsightSheet(InsightItem item) {
    final Color toneColor = _insightToneColor(item.tone);

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.title,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(
                              color: SparrowColors.foreground,
                              fontWeight: FontWeight.w800,
                            ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _SeverityPill(tone: item.tone),
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withOpacity(0.08)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Key metric',
                        style: SparrowTextStyles.caption(
                          context,
                          color: toneColor,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        item.metric,
                        style: SparrowTextStyles.amountTitle(
                          context,
                          color: toneColor,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        item.detail,
                        style: SparrowTextStyles.supporting(
                          context,
                          color: SparrowColors.foreground,
                          weight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        GlassPanel(
          tone: GlassPanelTone.midnight,
          title: 'Smart Insights',
          subtitle: 'Highlights from your spending history',
          trailing: FilledButton.tonal(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white.withOpacity(0.10),
              foregroundColor: SparrowColors.foreground,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            onPressed: _isGenerating ? null : _refreshInsights,
            child: Text(_isGenerating ? 'Generating...' : 'Refresh'),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Generated ${_generatedAt.month}/${_generatedAt.day}/${_generatedAt.year} ${_formatTime(_generatedAt)}',
                style: SparrowTextStyles.supporting(context),
              ),
              const SizedBox(height: 14),
              ...SparrowDemoData.insights.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _SmartInsightTile(
                    item: item,
                    onTap: () => _showInsightSheet(item),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GlassPanel(
          tone: GlassPanelTone.aurora,
          title: 'Moneyflow',
          subtitle: 'See where cash is moving',
          child: const MoneyflowBreakdown(),
        ),
      ],
    );
  }
}

String _formatTime(DateTime value) {
  final int hour = value.hour == 0
      ? 12
      : (value.hour > 12 ? value.hour - 12 : value.hour);
  final String minute = value.minute.toString().padLeft(2, '0');
  final String suffix = value.hour >= 12 ? 'PM' : 'AM';
  return '$hour:$minute $suffix';
}

Color _insightToneColor(InsightTone tone) {
  return switch (tone) {
    InsightTone.info => SparrowColors.cyan,
    InsightTone.positive => SparrowColors.emerald,
    InsightTone.warning => SparrowColors.amber,
  };
}

class _SmartInsightTile extends StatelessWidget {
  const _SmartInsightTile({required this.item, required this.onTap});

  final InsightItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color toneColor = _insightToneColor(item.tone);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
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
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: toneColor.withOpacity(0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _insightIcon(item.tone),
                  size: 18,
                  color: toneColor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(
                                  color: SparrowColors.foreground,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        _SeverityPill(tone: item.tone),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.detail,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: SparrowTextStyles.supporting(
                        context,
                        color: SparrowColors.textMuted.withOpacity(0.96),
                        weight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Text(
                          item.metric,
                          style: SparrowTextStyles.amountCompact(
                            context,
                            color: toneColor,
                          ),
                        ),
                        const Spacer(),
                        const Icon(
                          LucideIcons.chevron_right,
                          size: 18,
                          color: SparrowColors.textMuted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

IconData _insightIcon(InsightTone tone) {
  return switch (tone) {
    InsightTone.info => LucideIcons.sparkles,
    InsightTone.positive => LucideIcons.trending_up,
    InsightTone.warning => LucideIcons.triangle_alert,
  };
}

class _SeverityPill extends StatelessWidget {
  const _SeverityPill({required this.tone});

  final InsightTone tone;

  @override
  Widget build(BuildContext context) {
    final Color toneColor = _insightToneColor(tone);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: toneColor.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        tone.name,
        style: SparrowTextStyles.caption(
          context,
          color: toneColor,
          weight: FontWeight.w700,
        ),
      ),
    );
  }
}
