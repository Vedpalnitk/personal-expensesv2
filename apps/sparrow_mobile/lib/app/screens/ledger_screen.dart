// ignore_for_file: deprecated_member_use

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:intl/intl.dart';

import '../data/demo_data.dart';
import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/currency_toggle.dart';
import '../widgets/glass_panel.dart';

class LedgerScreen extends StatefulWidget {
  const LedgerScreen({
    super.key,
    required this.selectedCurrency,
    required this.onCurrencyChanged,
  });

  final CurrencyUnit selectedCurrency;
  final ValueChanged<CurrencyUnit> onCurrencyChanged;

  @override
  State<LedgerScreen> createState() => _LedgerScreenState();
}

class _LedgerScreenState extends State<LedgerScreen> {
  static const int _pageSize = 6;

  late final TextEditingController _searchController;
  LedgerKind? _kindFilter;
  String? _monthFilter;
  String? _categoryFilter;
  String? _accountFilter;
  _LedgerSortOption _sortOption = _LedgerSortOption.newestFirst;
  int _page = 1;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController()
      ..addListener(() {
        if (mounted) setState(() => _page = 1);
      });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String currencyCode = widget.selectedCurrency.name.toUpperCase();
    final List<LedgerRowData> scopedRows = SparrowDemoData.ledgerRows
        .where((row) => row.currency == currencyCode)
        .toList();
    final Map<String, String> monthOptions = {
      for (final row in scopedRows)
        _monthKey(row.dateValue): _monthLabel(row.dateValue),
    };
    final List<String> categoryOptions =
        scopedRows.map((row) => row.category).toSet().toList()..sort();
    final List<String> accountOptions =
        scopedRows.map((row) => row.account).toSet().toList()..sort();

    final List<LedgerRowData> filteredRows = scopedRows.where((row) {
      final String term = _searchController.text.trim().toLowerCase();
      if (_kindFilter != null && row.kind != _kindFilter) return false;
      if (_monthFilter != null && _monthKey(row.dateValue) != _monthFilter) {
        return false;
      }
      if (_categoryFilter != null && row.category != _categoryFilter) {
        return false;
      }
      if (_accountFilter != null && row.account != _accountFilter) return false;
      if (term.isEmpty) return true;
      return row.title.toLowerCase().contains(term) ||
          row.category.toLowerCase().contains(term) ||
          row.account.toLowerCase().contains(term) ||
          row.dateLabel.toLowerCase().contains(term) ||
          (row.notes?.toLowerCase().contains(term) ?? false);
    }).toList()..sort(_buildSortComparator(_sortOption));

    final int totalPages = math.max(
      1,
      (filteredRows.length / _pageSize).ceil(),
    );
    final int page = _page.clamp(1, totalPages);
    final List<LedgerRowData> currentRows = filteredRows
        .skip((page - 1) * _pageSize)
        .take(_pageSize)
        .toList();
    final bool hasActiveFilters =
        _searchController.text.isNotEmpty ||
        _kindFilter != null ||
        _monthFilter != null ||
        _categoryFilter != null ||
        _accountFilter != null ||
        _sortOption != _LedgerSortOption.newestFirst;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
      children: [
        GlassPanel(
          tone: GlassPanelTone.graphite,
          padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Spacer(),
                  CurrencyToggle(
                    value: widget.selectedCurrency,
                    onChanged: widget.onCurrencyChanged,
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _SearchField(
                controller: _searchController,
                onClear: _searchController.text.isEmpty
                    ? null
                    : () {
                        _searchController.clear();
                        setState(() => _page = 1);
                      },
              ),
              const SizedBox(height: 8),
              Text(
                '${filteredRows.length} transactions',
                style: SparrowTextStyles.supporting(
                  context,
                  weight: FontWeight.w400,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _FilterChip(
                icon: LucideIcons.funnel,
                label: _kindFilter == null
                    ? 'Type'
                    : 'Type: ${_kindLabel(_kindFilter!)}',
                active: _kindFilter != null,
                onTap: () => _showSelectionSheet<LedgerKind>(
                  context: context,
                  title: 'Transaction type',
                  selectedValue: _kindFilter,
                  allLabel: 'All types',
                  options: LedgerKind.values,
                  optionLabel: _kindLabel,
                  onSelected: (value) => setState(() {
                    _kindFilter = value;
                    _page = 1;
                  }),
                ),
              ),
              _FilterChip(
                icon: LucideIcons.calendar_search,
                label: _monthFilter == null
                    ? 'Month'
                    : monthOptions[_monthFilter] ?? 'Month',
                active: _monthFilter != null,
                onTap: () => _showSelectionSheet<String>(
                  context: context,
                  title: 'Month',
                  selectedValue: _monthFilter,
                  allLabel: 'All months',
                  options: monthOptions.keys.toList()
                    ..sort((a, b) => b.compareTo(a)),
                  optionLabel: (value) => monthOptions[value] ?? value,
                  onSelected: (value) => setState(() {
                    _monthFilter = value;
                    _page = 1;
                  }),
                ),
              ),
              _FilterChip(
                icon: LucideIcons.list_filter,
                label: _categoryFilter == null
                    ? 'Category'
                    : 'Category: $_categoryFilter',
                active: _categoryFilter != null,
                onTap: () => _showSelectionSheet<String>(
                  context: context,
                  title: 'Category',
                  selectedValue: _categoryFilter,
                  allLabel: 'All categories',
                  options: categoryOptions,
                  optionLabel: (value) => value,
                  onSelected: (value) => setState(() {
                    _categoryFilter = value;
                    _page = 1;
                  }),
                ),
              ),
              _FilterChip(
                icon: LucideIcons.wallet,
                label: _accountFilter == null
                    ? 'Account'
                    : 'Account: $_accountFilter',
                active: _accountFilter != null,
                onTap: () => _showSelectionSheet<String>(
                  context: context,
                  title: 'Account',
                  selectedValue: _accountFilter,
                  allLabel: 'All accounts',
                  options: accountOptions,
                  optionLabel: (value) => value,
                  onSelected: (value) => setState(() {
                    _accountFilter = value;
                    _page = 1;
                  }),
                ),
              ),
              _FilterChip(
                icon: LucideIcons.list_chevrons_up_down,
                label: _sortOption == _LedgerSortOption.newestFirst
                    ? 'Sort'
                    : 'Sort: ${_sortLabel(_sortOption)}',
                active: _sortOption != _LedgerSortOption.newestFirst,
                onTap: () => _showSelectionSheet<_LedgerSortOption>(
                  context: context,
                  title: 'Sort transactions',
                  selectedValue: _sortOption,
                  options: _LedgerSortOption.values,
                  optionLabel: _sortLabel,
                  onSelected: (value) => setState(() {
                    _sortOption = value ?? _LedgerSortOption.newestFirst;
                    _page = 1;
                  }),
                ),
              ),
              if (hasActiveFilters)
                _FilterChip(
                  icon: LucideIcons.x,
                  label: 'Clear',
                  active: false,
                  onTap: () {
                    _searchController.clear();
                    setState(() {
                      _kindFilter = null;
                      _monthFilter = null;
                      _categoryFilter = null;
                      _accountFilter = null;
                      _sortOption = _LedgerSortOption.newestFirst;
                      _page = 1;
                    });
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _LegendPill(label: 'Transfer In', color: SparrowColors.emerald),
            _LegendPill(label: 'Transfer Out', color: SparrowColors.rose),
          ],
        ),
        const SizedBox(height: 12),
        if (currentRows.isEmpty)
          const _LedgerEmptyState()
        else
          ..._buildLedgerSections(currentRows).entries.map(
            (section) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _LedgerMonthHeader(label: section.key),
                ...section.value.map(
                  (row) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _LedgerListRow(
                      row: row,
                      onTap: () => _showDetailSheet(context, row),
                    ),
                  ),
                ),
              ],
            ),
          ),
        if (currentRows.isNotEmpty) ...[
          const SizedBox(height: 4),
          _LedgerFooterPager(
            page: page,
            totalPages: totalPages,
            canGoBack: page > 1,
            canGoForward: page < totalPages,
            onPrevious: () {
              if (page <= 1) return;
              setState(() => _page = page - 1);
            },
            onNext: () {
              if (page >= totalPages) return;
              setState(() => _page = page + 1);
            },
          ),
        ],
      ],
    );
  }

  Future<void> _showSelectionSheet<T>({
    required BuildContext context,
    required String title,
    required T? selectedValue,
    String? allLabel,
    required List<T> options,
    required String Function(T) optionLabel,
    required ValueChanged<T?> onSelected,
  }) async {
    final T? selected = await showModalBottomSheet<T?>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _BottomSheetFrame(
          title: title,
          child: Column(
            children: [
              if (allLabel != null)
                _SheetOptionTile(
                  label: allLabel,
                  selected: selectedValue == null,
                  onTap: () => Navigator.of(sheetContext).pop(null),
                ),
              ...options.map(
                (option) => _SheetOptionTile(
                  label: optionLabel(option),
                  selected: selectedValue == option,
                  onTap: () => Navigator.of(sheetContext).pop(option),
                ),
              ),
            ],
          ),
        );
      },
    );

    onSelected(selected);
  }

  Future<void> _showDetailSheet(BuildContext context, LedgerRowData row) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return _LedgerDetailSheet(
          row: row,
          onEdit: row.isEditable
              ? () {
                  Navigator.of(sheetContext).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _showEditSheet(context, row);
                  });
                }
              : null,
          onDelete: row.isEditable
              ? () {
                  Navigator.of(sheetContext).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) _showDeletePrompt(context, row);
                  });
                }
              : null,
        );
      },
    );
  }

  Future<void> _showEditSheet(BuildContext context, LedgerRowData row) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _LedgerEditSheet(row: row),
    );
  }

  Future<void> _showDeletePrompt(
    BuildContext context,
    LedgerRowData row,
  ) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return _BottomSheetFrame(
          title: 'Delete entry',
          subtitle: 'This follows the same destructive flow as the web ledger.',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                row.title,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '${row.dateLabel} · ${row.amountLabel}',
                style: SparrowTextStyles.supporting(context),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: SparrowColors.rose.withOpacity(0.18),
                        foregroundColor: SparrowColors.foreground,
                      ),
                      onPressed: () {
                        Navigator.of(context).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Deleted ${row.title}'),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text('Delete'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.onClear});

  final TextEditingController controller;
  final VoidCallback? onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: TextField(
        controller: controller,
        style: Theme.of(
          context,
        ).textTheme.bodyMedium?.copyWith(color: SparrowColors.foreground),
        decoration: InputDecoration(
          hintText: 'Search description, category, notes',
          hintStyle: Theme.of(
            context,
          ).textTheme.bodyMedium?.copyWith(color: SparrowColors.textMuted),
          prefixIcon: const Icon(
            LucideIcons.search,
            size: 18,
            color: SparrowColors.textMuted,
          ),
          suffixIcon: onClear == null
              ? null
              : IconButton(
                  onPressed: onClear,
                  icon: const Icon(
                    LucideIcons.x,
                    size: 16,
                    color: SparrowColors.textMuted,
                  ),
                ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}

class _CompactPager extends StatelessWidget {
  const _CompactPager({
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
  });

  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _PagerButton(
          icon: LucideIcons.circle_chevron_left,
          enabled: canGoBack,
          onTap: onPrevious,
        ),
        const SizedBox(width: 8),
        _PagerButton(
          icon: LucideIcons.circle_chevron_right,
          enabled: canGoForward,
          onTap: onNext,
        ),
      ],
    );
  }
}

class _PagerButton extends StatelessWidget {
  const _PagerButton({
    required this.icon,
    required this.enabled,
    required this.onTap,
  });

  final IconData icon;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: Container(
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 16, color: SparrowColors.foreground),
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            color: active
                ? SparrowColors.cyan.withOpacity(0.10)
                : Colors.white.withOpacity(0.035),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? SparrowColors.cyan.withOpacity(0.36)
                  : Colors.white.withOpacity(0.06),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 13,
                color: active ? SparrowColors.cyan : SparrowColors.textMuted,
              ),
              const SizedBox(width: 7),
              Text(
                label,
                style: SparrowTextStyles.pillLabel(
                  context,
                  color: active
                      ? SparrowColors.foreground
                      : SparrowColors.textMuted,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendPill extends StatelessWidget {
  const _LegendPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withOpacity(0.36)),
      ),
      child: Text(
        label,
        style: SparrowTextStyles.pillLabel(
          context,
          color: color,
          weight: FontWeight.w500,
        ),
      ),
    );
  }
}

class _LedgerListRow extends StatelessWidget {
  const _LedgerListRow({required this.row, required this.onTap});

  final LedgerRowData row;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color tone = _kindTone(row.kind);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.title,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                      color: SparrowColors.foreground,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    '${row.dateLabel} · ${row.account}',
                    style: SparrowTextStyles.supporting(
                      context,
                      weight: FontWeight.w400,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _MetaPill(
                        label: row.category,
                        color: SparrowColors.foreground,
                      ),
                      if (row.isTransferIn)
                        const _MetaPill(
                          label: 'Transfer In',
                          color: SparrowColors.emerald,
                        ),
                      if (row.isTransferOut)
                        const _MetaPill(
                          label: 'Transfer Out',
                          color: SparrowColors.rose,
                        ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      row.amountLabel,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: tone,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      row.currency,
                      style: SparrowTextStyles.caption(
                        context,
                        color: SparrowColors.textMuted,
                        weight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Icon(
                    LucideIcons.chevron_right,
                    size: 14,
                    color: SparrowColors.textMuted.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LedgerDetailSheet extends StatelessWidget {
  const _LedgerDetailSheet({
    required this.row,
    required this.onEdit,
    required this.onDelete,
  });

  final LedgerRowData row;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final Color tone = _kindTone(row.kind);

    return _BottomSheetFrame(
      title: row.title,
      subtitle: 'Ledger details',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            row.amountLabel,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
              color: tone,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: _DetailTile(label: 'Date', value: row.dateLabel),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailTile(label: 'Account', value: row.account),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _DetailTile(label: 'Currency', value: row.currency),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _DetailTile(label: 'Type', value: _kindLabel(row.kind)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          _DetailTile(label: 'Category', value: row.category),
          if (row.notes != null && row.notes!.isNotEmpty) ...[
            const SizedBox(height: 10),
            _DetailTile(label: 'Notes', value: row.notes!),
          ],
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _MetaPill(label: row.category, color: SparrowColors.foreground),
              _MetaPill(label: _kindLabel(row.kind), color: tone),
              if (row.isTransferIn)
                const _MetaPill(
                  label: 'Transfer In',
                  color: SparrowColors.emerald,
                ),
              if (row.isTransferOut)
                const _MetaPill(
                  label: 'Transfer Out',
                  color: SparrowColors.rose,
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (row.isEditable) ...[
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.12),
                  foregroundColor: SparrowColors.foreground,
                ),
                onPressed: onEdit,
                child: const Text('Edit transaction'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: TextButton(
                onPressed: onDelete,
                style: TextButton.styleFrom(
                  foregroundColor: SparrowColors.rose,
                ),
                child: const Text('Delete entry'),
              ),
            ),
          ] else
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.04),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withOpacity(0.06)),
              ),
              child: Row(
                children: [
                  const Icon(
                    LucideIcons.circle_alert,
                    size: 16,
                    color: SparrowColors.textMuted,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Transfer rows are read-only, matching the web ledger.',
                      style: SparrowTextStyles.supporting(context),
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

class _DetailTile extends StatelessWidget {
  const _DetailTile({required this.label, required this.value});

  final String label;
  final String value;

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
          Text(label, style: SparrowTextStyles.caption(context)),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: SparrowColors.foreground),
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.09),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: SparrowTextStyles.pillLabel(
          context,
          color: color,
          weight: FontWeight.w600,
        ),
      ),
    );
  }
}

class _LedgerMonthHeader extends StatelessWidget {
  const _LedgerMonthHeader({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(2, 4, 2, 10),
      child: Text(
        label,
        style: SparrowTextStyles.eyebrow(
          context,
          color: SparrowColors.foreground.withOpacity(0.9),
        ),
      ),
    );
  }
}

class _LedgerFooterPager extends StatelessWidget {
  const _LedgerFooterPager({
    required this.page,
    required this.totalPages,
    required this.canGoBack,
    required this.canGoForward,
    required this.onPrevious,
    required this.onNext,
  });

  final int page;
  final int totalPages;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onPrevious;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Row(
        children: [
          Text(
            'Page $page of $totalPages',
            style: SparrowTextStyles.supporting(
              context,
              weight: FontWeight.w400,
            ),
          ),
          const Spacer(),
          _CompactPager(
            canGoBack: canGoBack,
            canGoForward: canGoForward,
            onPrevious: onPrevious,
            onNext: onNext,
          ),
        ],
      ),
    );
  }
}

class _LedgerEmptyState extends StatelessWidget {
  const _LedgerEmptyState();

  @override
  Widget build(BuildContext context) {
    return GlassPanel(
      tone: GlassPanelTone.graphite,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'No transactions match these filters',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SparrowColors.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Reset the filters or search term to see the current ledger rows.',
            style: SparrowTextStyles.supporting(context),
          ),
        ],
      ),
    );
  }
}

class _BottomSheetFrame extends StatelessWidget {
  const _BottomSheetFrame({
    required this.title,
    required this.child,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: EdgeInsets.fromLTRB(
          18,
          16,
          18,
          18 + MediaQuery.of(context).viewInsets.bottom,
        ),
        decoration: BoxDecoration(
          color: const Color.fromRGBO(5, 12, 30, 0.96),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
          boxShadow: const [
            BoxShadow(
              color: Color.fromRGBO(0, 0, 0, 0.28),
              blurRadius: 30,
              offset: Offset(0, 14),
            ),
          ],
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
                title,
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(subtitle!, style: SparrowTextStyles.supporting(context)),
              ],
              const SizedBox(height: 16),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetOptionTile extends StatelessWidget {
  const _SheetOptionTile({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          decoration: BoxDecoration(
            color: selected
                ? SparrowColors.cyan.withOpacity(0.10)
                : Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: selected
                  ? SparrowColors.cyan.withOpacity(0.45)
                  : Colors.white.withOpacity(0.06),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: SparrowColors.foreground,
                  ),
                ),
              ),
              if (selected)
                const Icon(
                  LucideIcons.check,
                  size: 16,
                  color: SparrowColors.cyan,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerEditSheet extends StatefulWidget {
  const _LedgerEditSheet({required this.row});

  final LedgerRowData row;

  @override
  State<_LedgerEditSheet> createState() => _LedgerEditSheetState();
}

class _LedgerEditSheetState extends State<_LedgerEditSheet> {
  late final TextEditingController _dateController;
  late final TextEditingController _amountController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _categoryController;
  late final TextEditingController _notesController;
  late LedgerKind _entryType;

  @override
  void initState() {
    super.initState();
    _entryType = widget.row.kind == LedgerKind.transfer
        ? LedgerKind.expense
        : widget.row.kind;
    _dateController = TextEditingController(
      text: DateFormat('yyyy-MM-dd').format(widget.row.dateValue),
    );
    _amountController = TextEditingController(
      text: widget.row.amount.abs().toStringAsFixed(
        widget.row.amount.truncateToDouble() == widget.row.amount ? 0 : 2,
      ),
    );
    _descriptionController = TextEditingController(text: widget.row.title);
    _categoryController = TextEditingController(text: widget.row.category);
    _notesController = TextEditingController(text: widget.row.notes ?? '');
  }

  @override
  void dispose() {
    _dateController.dispose();
    _amountController.dispose();
    _descriptionController.dispose();
    _categoryController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return _BottomSheetFrame(
      title: 'Edit transaction',
      subtitle: 'Matches the existing web ledger editor.',
      child: Column(
        children: [
          _EditField(
            label: 'Type',
            helper:
                'Conversion to income/investment works for statement-backed expense rows.',
            child: DropdownButtonFormField<LedgerKind>(
              value: _entryType,
              dropdownColor: const Color(0xFF07152F),
              decoration: _fieldDecoration(),
              items: const [
                DropdownMenuItem(
                  value: LedgerKind.expense,
                  child: Text('Expense'),
                ),
                DropdownMenuItem(
                  value: LedgerKind.income,
                  child: Text('Income'),
                ),
                DropdownMenuItem(
                  value: LedgerKind.investment,
                  child: Text('Investment'),
                ),
              ],
              onChanged: (value) {
                if (value != null) setState(() => _entryType = value);
              },
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _EditField(
                  label: 'Date',
                  child: TextField(
                    controller: _dateController,
                    decoration: _fieldDecoration(),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _EditField(
                  label: 'Amount (${widget.row.currency})',
                  child: TextField(
                    controller: _amountController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: _fieldDecoration(),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _EditField(
            label: 'Description',
            child: TextField(
              controller: _descriptionController,
              decoration: _fieldDecoration(),
            ),
          ),
          const SizedBox(height: 12),
          _EditField(
            label: 'Category',
            child: TextField(
              controller: _categoryController,
              decoration: _fieldDecoration(),
            ),
          ),
          const SizedBox(height: 12),
          _EditField(
            label: 'Notes',
            child: TextField(
              controller: _notesController,
              maxLines: 3,
              decoration: _fieldDecoration(),
            ),
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.12),
                foregroundColor: SparrowColors.foreground,
              ),
              onPressed: () {
                Navigator.of(context).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Saved ${_descriptionController.text.trim()}',
                    ),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration() {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withOpacity(0.06),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: Colors.white.withOpacity(0.08)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide(color: SparrowColors.cyan.withOpacity(0.45)),
      ),
    );
  }
}

class _EditField extends StatelessWidget {
  const _EditField({required this.label, required this.child, this.helper});

  final String label;
  final Widget child;
  final String? helper;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: SparrowTextStyles.caption(context)),
        const SizedBox(height: 6),
        child,
        if (helper != null) ...[
          const SizedBox(height: 6),
          Text(helper!, style: SparrowTextStyles.supporting(context)),
        ],
      ],
    );
  }
}

enum _LedgerSortOption {
  newestFirst,
  oldestFirst,
  amountHigh,
  amountLow,
  description,
}

String _kindLabel(LedgerKind kind) {
  switch (kind) {
    case LedgerKind.expense:
      return 'Expense';
    case LedgerKind.income:
      return 'Income';
    case LedgerKind.investment:
      return 'Investment';
    case LedgerKind.transfer:
      return 'Transfer';
  }
}

Color _kindTone(LedgerKind kind) {
  switch (kind) {
    case LedgerKind.expense:
      return SparrowColors.rose;
    case LedgerKind.income:
      return SparrowColors.emerald;
    case LedgerKind.investment:
      return SparrowColors.cyan;
    case LedgerKind.transfer:
      return SparrowColors.indigo;
  }
}

String _monthKey(DateTime value) {
  return '${value.year}-${value.month.toString().padLeft(2, '0')}';
}

String _monthLabel(DateTime value) {
  return DateFormat('MMM yyyy').format(DateTime(value.year, value.month));
}

String _sortLabel(_LedgerSortOption option) {
  switch (option) {
    case _LedgerSortOption.newestFirst:
      return 'Newest';
    case _LedgerSortOption.oldestFirst:
      return 'Oldest';
    case _LedgerSortOption.amountHigh:
      return 'Amount ↓';
    case _LedgerSortOption.amountLow:
      return 'Amount ↑';
    case _LedgerSortOption.description:
      return 'A-Z';
  }
}

int Function(LedgerRowData, LedgerRowData) _buildSortComparator(
  _LedgerSortOption option,
) {
  switch (option) {
    case _LedgerSortOption.newestFirst:
      return (a, b) => b.dateValue.compareTo(a.dateValue);
    case _LedgerSortOption.oldestFirst:
      return (a, b) => a.dateValue.compareTo(b.dateValue);
    case _LedgerSortOption.amountHigh:
      return (a, b) => b.amount.abs().compareTo(a.amount.abs());
    case _LedgerSortOption.amountLow:
      return (a, b) => a.amount.abs().compareTo(b.amount.abs());
    case _LedgerSortOption.description:
      return (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase());
  }
}

Map<String, List<LedgerRowData>> _buildLedgerSections(
  List<LedgerRowData> rows,
) {
  final Map<String, List<LedgerRowData>> sections =
      <String, List<LedgerRowData>>{};
  for (final LedgerRowData row in rows) {
    final String key = _monthLabel(row.dateValue);
    sections.putIfAbsent(key, () => <LedgerRowData>[]).add(row);
  }
  return sections;
}
