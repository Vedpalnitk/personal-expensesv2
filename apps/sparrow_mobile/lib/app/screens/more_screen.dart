// ignore_for_file: deprecated_member_use

import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/glass_panel.dart';

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        const GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'More',
          subtitle:
              'Existing web portal sections that remain accessible from mobile.',
          child: _MoreHeader(),
        ),
        const SizedBox(height: 16),
        ...SparrowDemoData.moreSections.map(
          (section) => Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: GlassPanel(
              tone: _toneForSection(section.title),
              title: section.title,
              subtitle: section.subtitle,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: section.items
                    .map(
                      (item) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            const Icon(
                              LucideIcons.chevron_right,
                              size: 18,
                              color: SparrowColors.textMuted,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                item,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(color: SparrowColors.foreground),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MoreHeader extends StatelessWidget {
  const _MoreHeader();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Income, Expenses, Investments, and Settings stay aligned to the web portal and can expand into dedicated mobile flows without changing their meaning.',
          style: SparrowTextStyles.supporting(context),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: const [
            _MoreTag(label: 'Profile'),
            _MoreTag(label: 'Currencies'),
            _MoreTag(label: 'Accounts'),
            _MoreTag(label: 'Ingestion'),
            _MoreTag(label: 'Income categories'),
            _MoreTag(label: 'Expense categories'),
          ],
        ),
      ],
    );
  }
}

class _MoreTag extends StatelessWidget {
  const _MoreTag({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: SparrowColors.border),
      ),
      child: Text(
        label,
        style: SparrowTextStyles.pillLabel(
          context,
          color: SparrowColors.foreground,
        ),
      ),
    );
  }
}

GlassPanelTone _toneForSection(String title) {
  switch (title) {
    case 'Income':
      return GlassPanelTone.aurora;
    case 'Expenses':
      return GlassPanelTone.sunset;
    case 'Investments':
      return GlassPanelTone.cobalt;
    case 'Settings':
      return GlassPanelTone.midnight;
  }
  return GlassPanelTone.graphite;
}
