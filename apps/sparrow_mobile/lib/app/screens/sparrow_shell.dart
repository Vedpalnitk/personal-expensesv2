// ignore_for_file: deprecated_member_use

import 'dart:ui';

import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import 'dashboard_screen.dart';
import 'goals_screen.dart';
import 'insights_screen.dart';
import 'ledger_screen.dart';
import 'more_screen.dart';

class SparrowShell extends StatefulWidget {
  const SparrowShell({super.key});

  @override
  State<SparrowShell> createState() => _SparrowShellState();
}

class _SparrowShellState extends State<SparrowShell> {
  int _currentIndex = 0;
  CurrencyUnit _selectedCurrency = CurrencyUnit.usd;

  static const List<_ShellTab> _tabs = [
    _ShellTab(label: 'Dashboard', icon: LucideIcons.chart_line),
    _ShellTab(label: 'Goals', icon: LucideIcons.target),
    _ShellTab(label: 'Insights', icon: LucideIcons.sparkles),
    _ShellTab(label: 'Ledger', icon: LucideIcons.chart_bar),
    _ShellTab(label: 'More', icon: LucideIcons.grid_2x2),
  ];

  @override
  Widget build(BuildContext context) {
    final List<Widget> screens = [
      DashboardScreen(
        selectedCurrency: _selectedCurrency,
        onCurrencyChanged: _handleCurrencyChanged,
      ),
      GoalsScreen(
        selectedCurrency: _selectedCurrency,
        onCurrencyChanged: _handleCurrencyChanged,
      ),
      InsightsScreen(
        selectedCurrency: _selectedCurrency,
        onCurrencyChanged: _handleCurrencyChanged,
      ),
      LedgerScreen(
        selectedCurrency: _selectedCurrency,
        onCurrencyChanged: _handleCurrencyChanged,
      ),
      const MoreScreen(),
    ];

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: const BoxDecoration(gradient: SparrowGradients.background),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const DecoratedBox(
              decoration: BoxDecoration(gradient: SparrowGradients.topGlow),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: SparrowGradients.warmGlow),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(gradient: SparrowGradients.coolGlow),
            ),
            SafeArea(
              bottom: false,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 10, 18, 2),
                    child: const Row(
                      children: [
                        _SparrowBrand(),
                        Spacer(),
                        _AccountAvatar(initials: 'VD'),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 104),
                      child: IndexedStack(
                        index: _currentIndex,
                        children: screens,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(12, 0, 12, 14),
        child: _ChromeSurface(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (int index = 0; index < _tabs.length; index++)
                _BottomNavItem(
                  tab: _tabs[index],
                  selected: index == _currentIndex,
                  onTap: () => setState(() => _currentIndex = index),
                ),
            ],
          ),
        ),
      ),
    );
  }

  void _handleCurrencyChanged(CurrencyUnit unit) {
    setState(() => _selectedCurrency = unit);
  }
}

class _SparrowBrand extends StatelessWidget {
  const _SparrowBrand();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 30,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.fromRGBO(116, 243, 255, 0.42),
            Color.fromRGBO(78, 143, 255, 0.24),
          ],
        ),
        boxShadow: const [
          BoxShadow(
            color: Color.fromRGBO(73, 221, 255, 0.08),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: const Icon(
        LucideIcons.bird,
        size: 15,
        color: Color.fromRGBO(238, 248, 255, 0.92),
      ),
    );
  }
}

class _AccountAvatar extends StatelessWidget {
  const _AccountAvatar({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 38,
      height: 38,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withOpacity(0.035),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          color: SparrowColors.foreground.withOpacity(0.86),
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _ChromeSurface extends StatelessWidget {
  const _ChromeSurface({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 14, 16, 14),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final BorderRadius radius = BorderRadius.circular(28);

    return ClipRRect(
      borderRadius: radius,
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            borderRadius: radius,
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.white.withOpacity(0.055),
                Colors.white.withOpacity(0.012),
              ],
            ),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
            boxShadow: const [
              BoxShadow(
                color: Color.fromRGBO(4, 16, 38, 0.24),
                blurRadius: 24,
                offset: Offset(0, 12),
              ),
            ],
          ),
          child: child,
        ),
      ),
    );
  }
}

class _BottomNavItem extends StatelessWidget {
  const _BottomNavItem({
    required this.tab,
    required this.selected,
    required this.onTap,
  });

  final _ShellTab tab;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withOpacity(0.10)
                : Colors.transparent,
            border: selected
                ? Border.all(color: Colors.white.withOpacity(0.08))
                : null,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                tab.icon,
                size: 20,
                color: selected
                    ? SparrowColors.foreground
                    : SparrowColors.textMuted,
              ),
              const SizedBox(height: 6),
              Text(
                tab.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: SparrowTextStyles.caption(
                  context,
                  color: selected
                      ? SparrowColors.foreground
                      : SparrowColors.textMuted,
                  weight: selected ? FontWeight.w700 : FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ShellTab {
  const _ShellTab({required this.label, required this.icon});

  final String label;
  final IconData icon;
}
