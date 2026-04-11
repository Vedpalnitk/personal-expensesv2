// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_lucide/flutter_lucide.dart';

import '../design/app_text_styles.dart';
import '../design/design_tokens.dart';
import '../widgets/glass_panel.dart';

class MoreScreen extends StatefulWidget {
  const MoreScreen({super.key});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  late List<_FolioOption> _folios;
  late List<_MemberItem> _members;
  late List<_AccountItem> _accounts;
  late List<_SimpleCategory> _incomeCategories;
  late Map<String, List<_SimpleCategory>> _expenseGroups;
  late final TextEditingController _importContentController;

  _MoreSection _activeSection = _MoreSection.profile;
  final Set<_AccountKind> _expandedAccountKinds = {_AccountKind.savings};
  final Set<String> _expandedExpenseGroups = {'Home'};

  late String _activeFolioId;
  String _primaryCurrency = 'USD';
  String _secondaryCurrency = 'INR';
  bool _showInactiveIncome = false;
  bool _dryRunImport = true;
  bool _showImportComposer = false;
  _ImportSource _importSource = _ImportSource.csv;
  late String _selectedImportAccountId;
  late String _selectedImportCurrency;
  String _importContent =
      '2026-09-08,Transport · Car insurance,-700.00\n2026-09-09,Payroll deposit,10500.00';

  int _nextAccountId = 5;
  int _nextIncomeCategoryId = 6;
  int _nextExpenseCategoryId = 8;

  @override
  void initState() {
    super.initState();
    _folios = const [
      _FolioOption(
        id: 'folio-vedpal',
        name: "vedpal's folio",
        role: 'Owner',
        memberCount: 3,
      ),
      _FolioOption(
        id: 'folio-family',
        name: 'family operations',
        role: 'Member',
        memberCount: 4,
      ),
    ];
    _members = const [
      _MemberItem(
        id: 'member-vedpal',
        name: 'vedpal',
        email: 'ved@gmail.com',
        role: 'Owner',
        status: 'Active',
        isYou: true,
      ),
      _MemberItem(
        id: 'member-aanya',
        name: 'aanya',
        email: 'aanya@sparrow.dev',
        role: 'Member',
        status: 'Active',
      ),
      _MemberItem(
        id: 'member-felix',
        name: 'felix',
        email: 'felix@sparrow.dev',
        role: 'Member',
        status: 'Pending',
      ),
    ];
    _accounts = const [
      _AccountItem(
        id: 'acct-1',
        name: 'Chase Checking',
        kind: _AccountKind.savings,
        currency: 'USD',
        balanceLabel: '\$29,469.19',
      ),
      _AccountItem(
        id: 'acct-2',
        name: 'ICICI Savings',
        kind: _AccountKind.savings,
        currency: 'INR',
        balanceLabel: '₹98,440.00',
      ),
      _AccountItem(
        id: 'acct-3',
        name: 'Fidelity Brokerage',
        kind: _AccountKind.investment,
        currency: 'USD',
        balanceLabel: '\$14,300.00',
      ),
      _AccountItem(
        id: 'acct-4',
        name: 'Amex Gold',
        kind: _AccountKind.creditCard,
        currency: 'USD',
        balanceLabel: '-\$860.00',
      ),
    ];
    _incomeCategories = const [
      _SimpleCategory(
        id: 'income-1',
        name: 'Salary',
        isSystem: true,
        isActive: true,
      ),
      _SimpleCategory(
        id: 'income-2',
        name: 'Bonus',
        isSystem: false,
        isActive: true,
      ),
      _SimpleCategory(
        id: 'income-3',
        name: 'Dividends',
        isSystem: false,
        isActive: true,
      ),
      _SimpleCategory(
        id: 'income-4',
        name: 'Consulting',
        isSystem: false,
        isActive: true,
      ),
      _SimpleCategory(
        id: 'income-5',
        name: 'Other income',
        isSystem: true,
        isActive: false,
      ),
    ];
    _expenseGroups = {
      'Home': const [
        _SimpleCategory(
          id: 'expense-1',
          name: 'Rent / Mortgage',
          isSystem: true,
          isActive: true,
        ),
        _SimpleCategory(
          id: 'expense-2',
          name: 'Utilities',
          isSystem: true,
          isActive: true,
        ),
        _SimpleCategory(
          id: 'expense-3',
          name: 'Maintenance',
          isSystem: false,
          isActive: false,
        ),
      ],
      'Transport': const [
        _SimpleCategory(
          id: 'expense-4',
          name: 'Car insurance',
          isSystem: true,
          isActive: true,
        ),
        _SimpleCategory(
          id: 'expense-5',
          name: 'Fuel',
          isSystem: true,
          isActive: true,
        ),
      ],
      'Food': const [
        _SimpleCategory(
          id: 'expense-6',
          name: 'Groceries',
          isSystem: true,
          isActive: true,
        ),
        _SimpleCategory(
          id: 'expense-7',
          name: 'Dining out',
          isSystem: false,
          isActive: false,
        ),
      ],
    };
    _activeFolioId = _folios.first.id;
    _selectedImportAccountId = _accounts.first.id;
    _selectedImportCurrency = _primaryCurrency;
    _importContentController = TextEditingController(text: _importContent);
  }

  @override
  void dispose() {
    _importContentController.dispose();
    super.dispose();
  }

  _MoreSection get _currentSection {
    return _MoreSection.values.contains(_activeSection)
        ? _activeSection
        : _MoreSection.profile;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        _buildSectionRail(context),
        const SizedBox(height: 16),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 220),
          child: KeyedSubtree(
            key: ValueKey(_currentSection),
            child: _buildSectionContent(context),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionRail(BuildContext context) {
    return SizedBox(
      height: 46,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemBuilder: (context, index) {
          final _MoreSection section = _MoreSection.values[index];
          return _SectionChip(
            label: section.shortLabel,
            count: _sectionCount(section),
            active: _currentSection == section,
            onTap: () => setState(() => _activeSection = section),
          );
        },
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemCount: _MoreSection.values.length,
      ),
    );
  }

  Widget _buildSectionContent(BuildContext context) {
    switch (_currentSection) {
      case _MoreSection.profile:
        return _buildProfileSection(context);
      case _MoreSection.currencies:
        return _buildCurrenciesSection(context);
      case _MoreSection.accounts:
        return _buildAccountsSection(context);
      case _MoreSection.income:
        return _buildIncomeSection(context);
      case _MoreSection.expenses:
        return _buildExpensesSection(context);
      case _MoreSection.ingestion:
        return _buildIngestionSection(context);
    }
  }

  Widget _buildProfileSection(BuildContext context) {
    return Column(
      children: [
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Account summary',
          subtitle: 'Session identity and current access context',
          trailing: _SettingsSecondaryButton(
            onPressed: () => _showAppNotice(context, 'Logged out preview only'),
            label: 'Log out',
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withOpacity(0.08),
                      border: Border.all(color: Colors.white.withOpacity(0.12)),
                    ),
                    child: Text(
                      'V',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: SparrowColors.foreground,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'vedpal',
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: SparrowColors.foreground,
                                fontWeight: FontWeight.w800,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Owner · ${_activeFolio.name}',
                          style: SparrowTextStyles.supporting(context),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              const _InfoField(label: 'Name', value: 'vedpal'),
              const SizedBox(height: 10),
              const _InfoField(label: 'Email', value: 'ved@gmail.com'),
              const SizedBox(height: 10),
              _InfoField(label: 'Role', value: _activeFolio.role),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Active folio',
          subtitle: 'Switch workspace context without leaving mobile',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ActionRow(
                icon: LucideIcons.layout_panel_left,
                title: _activeFolio.name,
                value:
                    '${_activeFolio.memberCount} members · ${_activeFolio.role}',
                profileStyle: true,
                onTap: () => _showFolioSheet(context),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _SettingsSecondaryButton(
                      onPressed: () => _showFolioSheet(context),
                      label: 'Switch folio',
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _SettingsSecondaryButton(
                      onPressed: () => _showAppNotice(
                        context,
                        'Create folio opens in the same mobile flow.',
                      ),
                      label: 'New folio',
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Member management',
          subtitle:
              'Keep the root page lightweight, then drill into the full admin flow',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _MetricStrip(
                children: [
                  _MetricStripTile(
                    label: 'Members',
                    value: '${_members.length}',
                    detail:
                        '1 owner · ${_members.where((member) => !member.isYou).length} others',
                    profileStyle: true,
                  ),
                  _MetricStripTile(
                    label: 'Invites',
                    value:
                        '${_members.where((member) => member.status == 'Pending').length}',
                    detail: 'Awaiting acceptance',
                    profileStyle: true,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ..._members
                  .take(2)
                  .map(
                    (member) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _MemberPreviewRow(member: member),
                    ),
                  ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                child: _SettingsSecondaryButton(
                  onPressed: () => _showMembersSheet(context),
                  label: 'Manage members',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Portal status',
          subtitle: 'Environment and sync confidence',
          child: Column(
            children: const [
              _InfoField(label: 'API target', value: 'http://127.0.0.1:5001'),
              SizedBox(height: 10),
              _InfoField(label: 'Metadata refresh', value: 'Updated 2m ago'),
              SizedBox(height: 10),
              _InfoField(
                label: 'Surface parity',
                value: 'Mobile shell aligned to web settings',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCurrenciesSection(BuildContext context) {
    return Column(
      children: [
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Currency selectors',
          subtitle: 'Use bottom sheets instead of dense inline controls',
          child: Column(
            children: [
              _ActionRow(
                icon: LucideIcons.badge_dollar_sign,
                title: 'Primary currency',
                value: _primaryCurrency,
                onTap: () => _showChoiceSheet<String>(
                  context: context,
                  title: 'Primary currency',
                  currentValue: _primaryCurrency,
                  options: _supportedCurrencies,
                  labelBuilder: (value) =>
                      '$value · ${_currencyDescription(value)}',
                  onSelected: (value) {
                    if (value == null) return;
                    setState(() {
                      _primaryCurrency = value;
                      if (_secondaryCurrency == _primaryCurrency) {
                        _secondaryCurrency = value == 'USD'
                            ? 'INR'
                            : _supportedCurrencies.first;
                      }
                      _selectedImportCurrency = _primaryCurrency;
                    });
                  },
                ),
              ),
              const SizedBox(height: 12),
              _ActionRow(
                icon: LucideIcons.arrow_right_left,
                title: 'Secondary currency',
                value: _secondaryCurrency,
                onTap: () => _showChoiceSheet<String>(
                  context: context,
                  title: 'Secondary currency',
                  currentValue: _secondaryCurrency,
                  options: _supportedCurrencies
                      .where((code) => code != _primaryCurrency)
                      .toList(),
                  labelBuilder: (value) =>
                      '$value · ${_currencyDescription(value)}',
                  onSelected: (value) {
                    if (value == null) return;
                    setState(() => _secondaryCurrency = value);
                  },
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAccountsSection(BuildContext context) {
    return Column(
      children: [
        ..._AccountKind.values.map(
          (kind) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildAccountGroupCard(context, kind),
          ),
        ),
      ],
    );
  }

  Widget _buildAccountGroupCard(BuildContext context, _AccountKind kind) {
    final List<_AccountItem> items = _accountsForKind(kind);
    final bool expanded = _expandedAccountKinds.contains(kind);

    return GlassPanel(
      tone: GlassPanelTone.graphite,
      title: kind.label,
      subtitle: '${items.length} accounts · ${kind.description}',
      trailing: IconButton(
        onPressed: () => setState(() {
          if (expanded) {
            _expandedAccountKinds.remove(kind);
          } else {
            _expandedAccountKinds.add(kind);
          }
        }),
        icon: Icon(
          expanded ? LucideIcons.chevron_up : LucideIcons.chevron_down,
          color: SparrowColors.foreground,
        ),
      ),
      child: Column(
        children: [
          ...items
              .take(expanded ? items.length : 2)
              .map(
                (account) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _AccountRow(
                    account: account,
                    onTap: () => _showAccountSheet(context, account: account),
                  ),
                ),
              ),
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _SettingsSecondaryButton(
                  onPressed: () => _showAccountSheet(context, kind: kind),
                  label: 'Add account',
                ),
              ),
              if (!expanded && items.length > 2) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _SettingsSecondaryButton(
                    onPressed: () =>
                        setState(() => _expandedAccountKinds.add(kind)),
                    label: 'See all (${items.length})',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIncomeSection(BuildContext context) {
    final List<_SimpleCategory> active = _incomeCategories
        .where((category) => category.isActive)
        .toList();
    final List<_SimpleCategory> inactive = _incomeCategories
        .where((category) => !category.isActive)
        .toList();

    return Column(
      children: [
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Active categories',
          subtitle: 'Tap any row for rename or state controls',
          trailing: _SettingsSecondaryButton(
            onPressed: () =>
                _showCategorySheet(context, kind: _MoreSection.income),
            label: 'Add',
          ),
          child: Column(
            children: active
                .map(
                  (category) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _CategoryRow(
                      category: category,
                      onTap: () => _showCategorySheet(
                        context,
                        kind: _MoreSection.income,
                        category: category,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ),
        if (inactive.isNotEmpty) ...[
          const SizedBox(height: 14),
          GlassPanel(
            tone: GlassPanelTone.graphite,
            title: 'Inactive categories',
            subtitle: 'Keep secondary content collapsed on mobile',
            trailing: IconButton(
              onPressed: () =>
                  setState(() => _showInactiveIncome = !_showInactiveIncome),
              icon: Icon(
                _showInactiveIncome
                    ? LucideIcons.chevron_up
                    : LucideIcons.chevron_down,
                color: SparrowColors.foreground,
              ),
            ),
            child: _showInactiveIncome
                ? Column(
                    children: inactive
                        .map(
                          (category) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _CategoryRow(
                              category: category,
                              onTap: () => _showCategorySheet(
                                context,
                                kind: _MoreSection.income,
                                category: category,
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  )
                : Text(
                    '${inactive.length} inactive categories hidden',
                    style: SparrowTextStyles.supporting(context),
                  ),
          ),
        ],
      ],
    );
  }

  Widget _buildExpensesSection(BuildContext context) {
    return Column(
      children: [
        ..._expenseGroups.entries.map(
          (entry) => Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: _buildExpenseGroupCard(context, entry.key, entry.value),
          ),
        ),
      ],
    );
  }

  Widget _buildExpenseGroupCard(
    BuildContext context,
    String group,
    List<_SimpleCategory> categories,
  ) {
    final bool expanded = _expandedExpenseGroups.contains(group);
    final List<_SimpleCategory> active = categories
        .where((category) => category.isActive)
        .toList();
    final List<_SimpleCategory> inactive = categories
        .where((category) => !category.isActive)
        .toList();

    return GlassPanel(
      tone: GlassPanelTone.graphite,
      title: group,
      subtitle: '${active.length} active · ${inactive.length} inactive',
      trailing: IconButton(
        onPressed: () => setState(() {
          if (expanded) {
            _expandedExpenseGroups.remove(group);
          } else {
            _expandedExpenseGroups.add(group);
          }
        }),
        icon: Icon(
          expanded ? LucideIcons.chevron_up : LucideIcons.chevron_down,
          color: SparrowColors.foreground,
        ),
      ),
      child: Column(
        children: [
          ...active
              .take(expanded ? active.length : 2)
              .map(
                (category) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _CategoryRow(
                    category: category,
                    onTap: () => _showCategorySheet(
                      context,
                      kind: _MoreSection.expenses,
                      group: group,
                      category: category,
                    ),
                  ),
                ),
              ),
          if (expanded && inactive.isNotEmpty) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                'Inactive',
                style: SparrowTextStyles.caption(context),
              ),
            ),
            const SizedBox(height: 10),
            ...inactive.map(
              (category) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CategoryRow(
                  category: category,
                  onTap: () => _showCategorySheet(
                    context,
                    kind: _MoreSection.expenses,
                    group: group,
                    category: category,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 4),
          Row(
            children: [
              Expanded(
                child: _SettingsSecondaryButton(
                  onPressed: () => _showCategorySheet(
                    context,
                    kind: _MoreSection.expenses,
                    group: group,
                  ),
                  label: 'Add category',
                ),
              ),
              if (!expanded && categories.length > 2) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: _SettingsSecondaryButton(
                    onPressed: () =>
                        setState(() => _expandedExpenseGroups.add(group)),
                    label: 'Expand (${categories.length})',
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildIngestionSection(BuildContext context) {
    final _AccountItem selectedAccount = _accounts.firstWhere(
      (account) => account.id == _selectedImportAccountId,
    );

    return Column(
      children: [
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Import source',
          subtitle:
              'Keep source selection light before opening the heavier composer',
          child: Column(
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: _ImportSource.values
                    .map(
                      (source) => _SectionChip(
                        label: source.label,
                        active: _importSource == source,
                        onTap: () => setState(() => _importSource = source),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 14),
              _SettingsToggleRow(
                icon: LucideIcons.flask_conical,
                title: 'Dry run import',
                value: _dryRunImport,
                onChanged: (value) => setState(() => _dryRunImport = value),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Target configuration',
          subtitle: 'Map statements before running the import',
          child: Column(
            children: [
              _ActionRow(
                icon: LucideIcons.wallet,
                title: 'Account',
                value: selectedAccount.name,
                onTap: () => _showChoiceSheet<String>(
                  context: context,
                  title: 'Import account',
                  currentValue: _selectedImportAccountId,
                  options: _accounts.map((account) => account.id).toList(),
                  labelBuilder: (value) {
                    final _AccountItem account = _accounts.firstWhere(
                      (item) => item.id == value,
                    );
                    return '${account.name} · ${account.currency}';
                  },
                  onSelected: (value) {
                    if (value == null) return;
                    setState(() => _selectedImportAccountId = value);
                  },
                ),
              ),
              const SizedBox(height: 12),
              _ActionRow(
                icon: LucideIcons.badge_dollar_sign,
                title: 'Import currency',
                value: _selectedImportCurrency,
                onTap: () => _showChoiceSheet<String>(
                  context: context,
                  title: 'Import currency',
                  currentValue: _selectedImportCurrency,
                  options: [_primaryCurrency, _secondaryCurrency],
                  labelBuilder: (value) =>
                      '$value · ${_currencyDescription(value)}',
                  onSelected: (value) {
                    if (value == null) return;
                    setState(() => _selectedImportCurrency = value);
                  },
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Content input',
          subtitle: 'Hide the heavy editor until the user asks for it',
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: _SettingsSecondaryButton(
                  onPressed: () => setState(
                    () => _showImportComposer = !_showImportComposer,
                  ),
                  label: _showImportComposer ? 'Hide composer' : 'Add content',
                ),
              ),
              if (_showImportComposer) ...[
                const SizedBox(height: 14),
                _SheetField(
                  controller: _importContentController,
                  label: 'Statement content',
                  hintText: 'Paste statement text or CSV content',
                  maxLines: 7,
                  onChanged: (value) => _importContent = value,
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 14),
        GlassPanel(
          tone: GlassPanelTone.graphite,
          title: 'Import action',
          subtitle: 'Run the import once the source and target are ready',
          child: SizedBox(
            width: double.infinity,
            child: _SettingsPrimaryButton(
              onPressed: () => _showAppNotice(
                context,
                _dryRunImport
                    ? 'Dry import preview complete.'
                    : 'Transaction import submitted.',
              ),
              label: _dryRunImport ? 'Run dry import' : 'Import transactions',
            ),
          ),
        ),
      ],
    );
  }

  int? _sectionCount(_MoreSection section) {
    switch (section) {
      case _MoreSection.profile:
      case _MoreSection.currencies:
        return null;
      case _MoreSection.accounts:
        return _accounts.length;
      case _MoreSection.income:
        return _incomeCategories.where((category) => category.isActive).length;
      case _MoreSection.expenses:
        return _expenseGroups.values
            .expand((items) => items)
            .where((category) => category.isActive)
            .length;
      case _MoreSection.ingestion:
        return null;
    }
  }

  _FolioOption get _activeFolio =>
      _folios.firstWhere((folio) => folio.id == _activeFolioId);

  List<_AccountItem> _accountsForKind(_AccountKind kind) {
    return _accounts.where((account) => account.kind == kind).toList();
  }

  Future<void> _showFolioSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return _SheetScaffold(
          title: 'Switch folio',
          child: Column(
            children: _folios
                .map(
                  (folio) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ActionRow(
                      icon: folio.id == _activeFolioId
                          ? LucideIcons.circle_check
                          : LucideIcons.layout_panel_left,
                      title: folio.name,
                      value: '${folio.role} · ${folio.memberCount} members',
                      profileStyle: true,
                      onTap: () {
                        setState(() => _activeFolioId = folio.id);
                        Navigator.of(context).pop();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  Future<void> _showMembersSheet(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        final TextEditingController nameController = TextEditingController();
        final TextEditingController emailController = TextEditingController();
        final TextEditingController passwordController =
            TextEditingController();

        return StatefulBuilder(
          builder: (context, setModalState) {
            return _SheetScaffold(
              title: 'Manage members',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Invite members without turning the root screen into a giant desktop form.',
                    style: SparrowTextStyles.supporting(context),
                  ),
                  const SizedBox(height: 16),
                  _SheetField(
                    controller: nameController,
                    label: 'Name (optional)',
                  ),
                  const SizedBox(height: 12),
                  _SheetField(controller: emailController, label: 'Email'),
                  const SizedBox(height: 12),
                  _SheetField(
                    controller: passwordController,
                    label: 'Temp password',
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: _SettingsSecondaryButton(
                      onPressed: () {
                        if (emailController.text.trim().isEmpty) return;
                        setState(() {
                          _members = [
                            ..._members,
                            _MemberItem(
                              id: 'member-${_members.length + 1}',
                              name: nameController.text.trim().isEmpty
                                  ? 'new member'
                                  : nameController.text.trim(),
                              email: emailController.text.trim(),
                              role: 'Member',
                              status: 'Pending',
                            ),
                          ];
                        });
                        Navigator.of(sheetContext).pop();
                        _showAppNotice(context, 'Invite created.');
                      },
                      label: 'Invite member',
                    ),
                  ),
                  const SizedBox(height: 18),
                  ..._members.map(
                    (member) => Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: _innerCardDecoration(),
                        child: Row(
                          children: [
                            Expanded(child: _MemberPreviewRow(member: member)),
                            PopupMenuButton<String>(
                              color: const Color(0xFF112446),
                              iconColor: SparrowColors.foreground,
                              onSelected: (value) {
                                if (value == 'toggle') {
                                  setState(() {
                                    _members = _members
                                        .map(
                                          (item) => item.id == member.id
                                              ? item.copyWith(
                                                  role: item.role == 'Owner'
                                                      ? 'Member'
                                                      : 'Owner',
                                                )
                                              : item,
                                        )
                                        .toList();
                                  });
                                  setModalState(() {});
                                }
                                if (value == 'remove' && !member.isYou) {
                                  setState(() {
                                    _members = _members
                                        .where((item) => item.id != member.id)
                                        .toList();
                                  });
                                  setModalState(() {});
                                }
                              },
                              itemBuilder: (context) => [
                                const PopupMenuItem(
                                  value: 'toggle',
                                  child: Text('Toggle owner/member'),
                                ),
                                if (!member.isYou)
                                  const PopupMenuItem(
                                    value: 'remove',
                                    child: Text('Remove member'),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showAccountSheet(
    BuildContext context, {
    _AccountItem? account,
    _AccountKind? kind,
  }) async {
    final bool editing = account != null;
    final TextEditingController nameController = TextEditingController(
      text: account?.name ?? '',
    );
    String selectedCurrency = account?.currency ?? _primaryCurrency;
    _AccountKind selectedKind = account?.kind ?? kind ?? _AccountKind.savings;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return _SheetScaffold(
              title: editing ? 'Edit account' : 'Add account',
              child: Column(
                children: [
                  _SheetField(
                    controller: nameController,
                    label: 'Account name',
                  ),
                  const SizedBox(height: 12),
                  _ActionRow(
                    icon: LucideIcons.layers,
                    title: 'Category',
                    value: selectedKind.label,
                    onTap: () => _showChoiceSheet<_AccountKind>(
                      context: context,
                      title: 'Account category',
                      currentValue: selectedKind,
                      options: _AccountKind.values,
                      labelBuilder: (value) => value.label,
                      onSelected: (value) {
                        if (value == null) return;
                        setModalState(() => selectedKind = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  _ActionRow(
                    icon: LucideIcons.badge_dollar_sign,
                    title: 'Currency',
                    value: selectedCurrency,
                    onTap: () => _showChoiceSheet<String>(
                      context: context,
                      title: 'Account currency',
                      currentValue: selectedCurrency,
                      options: _supportedCurrencies,
                      labelBuilder: (value) =>
                          '$value · ${_currencyDescription(value)}',
                      onSelected: (value) {
                        if (value == null) return;
                        setModalState(() => selectedCurrency = value);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: _SettingsPrimaryButton(
                      onPressed: () {
                        if (nameController.text.trim().isEmpty) return;
                        setState(() {
                          if (editing) {
                            _accounts = _accounts
                                .map(
                                  (item) => item.id == account.id
                                      ? item.copyWith(
                                          name: nameController.text.trim(),
                                          currency: selectedCurrency,
                                          kind: selectedKind,
                                        )
                                      : item,
                                )
                                .toList();
                          } else {
                            _accounts = [
                              ..._accounts,
                              _AccountItem(
                                id: 'acct-${_nextAccountId++}',
                                name: nameController.text.trim(),
                                kind: selectedKind,
                                currency: selectedCurrency,
                                balanceLabel: selectedCurrency == 'USD'
                                    ? '\$0.00'
                                    : '₹0.00',
                              ),
                            ];
                          }
                        });
                        Navigator.of(sheetContext).pop();
                      },
                      label: editing ? 'Save account' : 'Create account',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showCategorySheet(
    BuildContext context, {
    required _MoreSection kind,
    String? group,
    _SimpleCategory? category,
  }) async {
    final bool editing = category != null;
    final TextEditingController controller = TextEditingController(
      text: category?.name ?? '',
    );
    bool isActive = category?.isActive ?? true;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return _SheetScaffold(
              title: editing ? 'Edit category' : 'Add category',
              child: Column(
                children: [
                  _SheetField(controller: controller, label: 'Category name'),
                  const SizedBox(height: 12),
                  _SettingsToggleRow(
                    icon: LucideIcons.circle_dot,
                    title: 'Active in forms',
                    value: isActive,
                    onChanged: (value) => setModalState(() => isActive = value),
                  ),
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    child: _SettingsPrimaryButton(
                      onPressed: () {
                        if (controller.text.trim().isEmpty) return;
                        setState(() {
                          if (kind == _MoreSection.income) {
                            if (editing) {
                              _incomeCategories = _incomeCategories
                                  .map(
                                    (item) => item.id == category.id
                                        ? item.copyWith(
                                            name: controller.text.trim(),
                                            isActive: isActive,
                                          )
                                        : item,
                                  )
                                  .toList();
                            } else {
                              _incomeCategories = [
                                ..._incomeCategories,
                                _SimpleCategory(
                                  id: 'income-${_nextIncomeCategoryId++}',
                                  name: controller.text.trim(),
                                  isSystem: false,
                                  isActive: isActive,
                                ),
                              ];
                            }
                          } else if (group != null) {
                            final List<_SimpleCategory> current =
                                _expenseGroups[group] ?? const [];
                            if (editing) {
                              _expenseGroups = {
                                ..._expenseGroups,
                                group: current
                                    .map(
                                      (item) => item.id == category.id
                                          ? item.copyWith(
                                              name: controller.text.trim(),
                                              isActive: isActive,
                                            )
                                          : item,
                                    )
                                    .toList(),
                              };
                            } else {
                              _expenseGroups = {
                                ..._expenseGroups,
                                group: [
                                  ...current,
                                  _SimpleCategory(
                                    id: 'expense-${_nextExpenseCategoryId++}',
                                    name: controller.text.trim(),
                                    isSystem: false,
                                    isActive: isActive,
                                  ),
                                ],
                              };
                            }
                          }
                        });
                        Navigator.of(sheetContext).pop();
                      },
                      label: editing ? 'Save category' : 'Create category',
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showChoiceSheet<T>({
    required BuildContext context,
    required String title,
    required T? currentValue,
    required List<T> options,
    required String Function(T) labelBuilder,
    required ValueChanged<T?> onSelected,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF08142C),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) {
        return _SheetScaffold(
          title: title,
          child: Column(
            children: options
                .map(
                  (option) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _ActionRow(
                      icon: option == currentValue
                          ? LucideIcons.circle_check
                          : LucideIcons.chevron_right,
                      title: labelBuilder(option),
                      onTap: () {
                        onSelected(option);
                        Navigator.of(sheetContext).pop();
                      },
                    ),
                  ),
                )
                .toList(),
          ),
        );
      },
    );
  }

  void _showAppNotice(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF112446),
        content: Text(message),
      ),
    );
  }

  BoxDecoration _innerCardDecoration() {
    return BoxDecoration(
      color: Colors.white.withOpacity(0.06),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: Colors.white.withOpacity(0.08)),
    );
  }

  String _currencyDescription(String code) {
    switch (code) {
      case 'USD':
        return 'US Dollar';
      case 'INR':
        return 'Indian Rupee';
      case 'EUR':
        return 'Euro';
      case 'GBP':
        return 'British Pound';
    }
    return code;
  }
}

const List<String> _supportedCurrencies = ['USD', 'INR', 'EUR', 'GBP'];

enum _MoreSection {
  profile('Profile'),
  currencies('Currencies'),
  accounts('Accounts'),
  income('Income'),
  expenses('Expenses'),
  ingestion('Ingestion');

  const _MoreSection(this.shortLabel);

  final String shortLabel;
}

enum _AccountKind {
  savings(
    label: 'Savings / Checking',
    shortLabel: 'Cash',
    description: 'Daily-use and reserve accounts',
    tone: GlassPanelTone.cobalt,
  ),
  deposit(
    label: 'Deposits',
    shortLabel: 'Deposits',
    description: 'Recurring and term deposits',
    tone: GlassPanelTone.aurora,
  ),
  investment(
    label: 'Investments',
    shortLabel: 'Invest',
    description: 'Brokerage and long-term holdings',
    tone: GlassPanelTone.midnight,
  ),
  creditCard(
    label: 'Credit Cards',
    shortLabel: 'Cards',
    description: 'Repayments and statement accounts',
    tone: GlassPanelTone.rose,
  );

  const _AccountKind({
    required this.label,
    required this.shortLabel,
    required this.description,
    required this.tone,
  });

  final String label;
  final String shortLabel;
  final String description;
  final GlassPanelTone tone;
}

enum _ImportSource {
  csv('CSV'),
  text('Text'),
  pdf('PDF'),
  ofx('OFX');

  const _ImportSource(this.label);

  final String label;
}

class _SectionChip extends StatelessWidget {
  const _SectionChip({
    required this.label,
    required this.active,
    required this.onTap,
    this.count,
  });

  final String label;
  final int? count;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: active
                ? const Color.fromRGBO(44, 212, 255, 0.16)
                : Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: active
                  ? const Color.fromRGBO(44, 212, 255, 0.56)
                  : SparrowColors.border,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: SparrowTextStyles.pillLabel(
                  context,
                  color: active ? SparrowColors.cyan : SparrowColors.foreground,
                ),
              ),
              if (count != null) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '$count',
                    style: SparrowTextStyles.caption(
                      context,
                      color: SparrowColors.foreground,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsSecondaryButton extends StatelessWidget {
  const _SettingsSecondaryButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton.tonal(
      style: FilledButton.styleFrom(
        backgroundColor: Colors.white.withOpacity(0.10),
        foregroundColor: SparrowColors.foreground,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(999)),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class _SettingsPrimaryButton extends StatelessWidget {
  const _SettingsPrimaryButton({required this.label, required this.onPressed});

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      style: FilledButton.styleFrom(
        backgroundColor: SparrowColors.cyan,
        foregroundColor: SparrowColors.backgroundTop,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        textStyle: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      onPressed: onPressed,
      child: Text(label),
    );
  }
}

class _InfoField extends StatelessWidget {
  const _InfoField({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label.toUpperCase(), style: SparrowTextStyles.caption(context)),
          const SizedBox(height: 6),
          Text(
            value,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SparrowColors.foreground,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricStrip extends StatelessWidget {
  const _MetricStrip({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: children
          .map(
            (child) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: child,
            ),
          )
          .toList(),
    );
  }
}

class _MetricStripTile extends StatelessWidget {
  const _MetricStripTile({
    required this.label,
    required this.value,
    required this.detail,
    this.profileStyle = false,
  });

  final String label;
  final String value;
  final String detail;
  final bool profileStyle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: SparrowTextStyles.caption(
              context,
              color: profileStyle
                  ? SparrowColors.textMuted
                  : SparrowColors.cyan.withOpacity(0.92),
              weight: profileStyle ? FontWeight.w600 : FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: profileStyle
                ? SparrowTextStyles.amountCompact(context)
                : SparrowTextStyles.amountTitle(
                    context,
                  ).copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            detail,
            style: SparrowTextStyles.supporting(
              context,
              color: profileStyle
                  ? SparrowColors.textMuted
                  : SparrowColors.textMuted.withOpacity(0.96),
              weight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.title,
    this.value,
    this.profileStyle = false,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? value;
  final bool profileStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 18, color: SparrowColors.textMuted),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: profileStyle
                          ? Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: SparrowColors.foreground,
                              fontWeight: FontWeight.w700,
                            )
                          : value == null
                          ? Theme.of(context).textTheme.titleSmall?.copyWith(
                              color: SparrowColors.foreground,
                              fontWeight: FontWeight.w600,
                            )
                          : SparrowTextStyles.caption(
                              context,
                              color: SparrowColors.cyan.withOpacity(0.92),
                              weight: FontWeight.w700,
                            ),
                    ),
                    if (value != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        value!,
                        style: profileStyle
                            ? SparrowTextStyles.supporting(context)
                            : Theme.of(context).textTheme.titleSmall?.copyWith(
                                color: SparrowColors.foreground,
                                fontWeight: FontWeight.w600,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              const Icon(
                LucideIcons.chevron_right,
                size: 18,
                color: SparrowColors.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsToggleRow extends StatelessWidget {
  const _SettingsToggleRow({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
  });

  final IconData icon;
  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.08)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: SparrowColors.textMuted),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: Theme.of(context).textTheme.titleSmall?.copyWith(
                color: SparrowColors.foreground,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: SparrowColors.cyan,
          ),
        ],
      ),
    );
  }
}

class _MemberPreviewRow extends StatelessWidget {
  const _MemberPreviewRow({required this.member});

  final _MemberItem member;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white.withOpacity(0.08),
            border: Border.all(color: Colors.white.withOpacity(0.12)),
          ),
          child: Text(
            member.name.characters.first.toUpperCase(),
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: SparrowColors.foreground,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                member.name + (member.isYou ? ' · You' : ''),
                style: Theme.of(context).textTheme.titleSmall?.copyWith(
                  color: SparrowColors.foreground,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${member.email} · ${member.role}',
                style: SparrowTextStyles.supporting(context),
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: member.status == 'Active'
                ? const Color.fromRGBO(40, 214, 126, 0.16)
                : Colors.white.withOpacity(0.08),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            member.status,
            style: SparrowTextStyles.caption(
              context,
              color: member.status == 'Active'
                  ? SparrowColors.emerald
                  : SparrowColors.textMuted,
            ),
          ),
        ),
      ],
    );
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({required this.account, required this.onTap});

  final _AccountItem account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Row(
            children: [
              const Icon(
                LucideIcons.wallet_cards,
                size: 18,
                color: SparrowColors.textMuted,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      account.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: SparrowColors.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${account.currency} · ${account.kind.shortLabel}',
                      style: SparrowTextStyles.supporting(
                        context,
                        color: SparrowColors.textMuted.withOpacity(0.96),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                account.balanceLabel,
                style: SparrowTextStyles.amountCompact(context),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.category, required this.onTap});

  final _SimpleCategory category;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.06),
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
                      category.name,
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                        color: SparrowColors.foreground,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      category.isSystem ? 'System category' : 'Custom category',
                      style: SparrowTextStyles.supporting(
                        context,
                        color: SparrowColors.textMuted.withOpacity(0.96),
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: category.isActive
                      ? const Color.fromRGBO(40, 214, 126, 0.16)
                      : Colors.white.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  category.isActive ? 'Active' : 'Inactive',
                  style: SparrowTextStyles.caption(
                    context,
                    color: category.isActive
                        ? SparrowColors.emerald
                        : SparrowColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SheetScaffold extends StatelessWidget {
  const _SheetScaffold({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final double bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(18, 18, 18, 18 + bottomInset),
        child: Column(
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
            Text(
              title,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: SparrowColors.foreground,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 18),
            child,
          ],
        ),
      ),
    );
  }
}

class _SheetField extends StatelessWidget {
  const _SheetField({
    required this.controller,
    required this.label,
    this.hintText,
    this.maxLines = 1,
    this.onChanged,
  });

  final TextEditingController controller;
  final String label;
  final String? hintText;
  final int maxLines;
  final ValueChanged<String>? onChanged;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      onChanged: onChanged,
      style: Theme.of(
        context,
      ).textTheme.bodyMedium?.copyWith(color: SparrowColors.foreground),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: SparrowTextStyles.supporting(context),
        hintText: hintText,
        hintStyle: SparrowTextStyles.supporting(context),
        alignLabelWithHint: maxLines > 1,
        filled: true,
        fillColor: Colors.white.withOpacity(0.06),
        contentPadding: const EdgeInsets.all(14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: Colors.white.withOpacity(0.12)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(18)),
          borderSide: BorderSide(color: SparrowColors.cyan),
        ),
      ),
    );
  }
}

class _FolioOption {
  const _FolioOption({
    required this.id,
    required this.name,
    required this.role,
    required this.memberCount,
  });

  final String id;
  final String name;
  final String role;
  final int memberCount;
}

class _MemberItem {
  const _MemberItem({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    required this.status,
    this.isYou = false,
  });

  final String id;
  final String name;
  final String email;
  final String role;
  final String status;
  final bool isYou;

  _MemberItem copyWith({String? role, String? status}) {
    return _MemberItem(
      id: id,
      name: name,
      email: email,
      role: role ?? this.role,
      status: status ?? this.status,
      isYou: isYou,
    );
  }
}

class _AccountItem {
  const _AccountItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.currency,
    required this.balanceLabel,
  });

  final String id;
  final String name;
  final _AccountKind kind;
  final String currency;
  final String balanceLabel;

  _AccountItem copyWith({String? name, _AccountKind? kind, String? currency}) {
    return _AccountItem(
      id: id,
      name: name ?? this.name,
      kind: kind ?? this.kind,
      currency: currency ?? this.currency,
      balanceLabel: balanceLabel,
    );
  }
}

class _SimpleCategory {
  const _SimpleCategory({
    required this.id,
    required this.name,
    required this.isSystem,
    required this.isActive,
  });

  final String id;
  final String name;
  final bool isSystem;
  final bool isActive;

  _SimpleCategory copyWith({String? name, bool? isActive}) {
    return _SimpleCategory(
      id: id,
      name: name ?? this.name,
      isSystem: isSystem,
      isActive: isActive ?? this.isActive,
    );
  }
}
