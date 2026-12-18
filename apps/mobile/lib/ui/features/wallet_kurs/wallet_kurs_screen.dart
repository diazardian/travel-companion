import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/finance_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';

class WalletKursScreen extends StatefulWidget {
  const WalletKursScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<WalletKursScreen> createState() => _WalletKursScreenState();
}

class _WalletKursScreenState extends State<WalletKursScreen> {
  final TextEditingController _amountCtrl = TextEditingController(text: '100');
  final NumberFormat _numFmt = NumberFormat('#,##0', 'en_US');
  String _expenseFilter = 'all';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Smart cached: only loads multi-rates once for the active base currency
      widget.appState.ensureMultiRatesLoaded();
    });
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  List<String> _presetsForCurrency(String code) {
    switch (code.toUpperCase()) {
      case 'IDR':
      case 'VND':
        return ['50000', '100000', '500000', '1000000'];
      case 'JPY':
      case 'KRW':
        return ['500', '1000', '5000', '10000'];
      case 'THB':
      case 'PHP':
      case 'TWD':
        return ['100', '500', '1000', '2000'];
      default:
        return ['10', '50', '100', '500'];
    }
  }

  Future<void> _pickCurrency({required bool isBase}) async {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final p = context.palette;
    final current =
        isBase ? widget.appState.liveRate.base : widget.appState.liveRate.target;

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) {
        var search = '';
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final filtered = CurrencyInfo.catalog.where((c) {
              if (search.isEmpty) return true;
              final q = search.toLowerCase();
              return c.code.toLowerCase().contains(q) ||
                  c.nameEn.toLowerCase().contains(q) ||
                  c.nameId.toLowerCase().contains(q);
            }).toList();
            return SafeArea(
              top: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  20,
                  14,
                  20,
                  MediaQuery.viewInsetsOf(ctx).bottom + 16,
                ),
                child: SizedBox(
                  height: MediaQuery.sizeOf(ctx).height * 0.72,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Center(
                        child: Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: p.strongBorder,
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.selectCurrency,
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (v) => setModalState(() => search = v),
                        decoration: InputDecoration(
                          hintText: isEn
                              ? 'Search currency code or name...'
                              : 'Cari kode atau nama mata uang...',
                          prefixIcon: const Icon(Icons.search_rounded),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Expanded(
                        child: ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, _) =>
                              Divider(color: p.hairline),
                          itemBuilder: (_, idx) {
                            final c = filtered[idx];
                            final selected = c.code == current;
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Container(
                                width: 46,
                                height: 38,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: selected ? p.coralSoft : p.subtle,
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: selected ? p.coral : p.hairline,
                                  ),
                                ),
                                child: Text(
                                  c.code,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                    color: selected ? p.coral : p.textPrimary,
                                  ),
                                ),
                              ),
                              title: Text(c.label(isEn)),
                              subtitle: Text('${c.code} · ${c.symbol}'),
                              trailing: selected
                                  ? Icon(Icons.check_circle_rounded,
                                      color: p.coral)
                                  : null,
                              onTap: () => Navigator.of(ctx).pop(c.code),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );

    if (chosen == null || !mounted) return;
    if (isBase) {
      await widget.appState.fetchLiveRatePair(
        baseCurrency: chosen,
        targetCurrency: widget.appState.liveRate.target,
      );
      _amountCtrl.text = _presetsForCurrency(chosen)[1];
    } else {
      await widget.appState.fetchLiveRatePair(
        baseCurrency: widget.appState.liveRate.base,
        targetCurrency: chosen,
      );
    }
    if (mounted) setState(() {});
  }

  void _openEditBudgetDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEn = Localizations.localeOf(context).languageCode == 'en';
    final budgetCtrl = TextEditingController(
      text: widget.appState.activeTrip.totalBudgetHome.round().toString(),
    );

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.editBudget),
        content: TextField(
          controller: budgetCtrl,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText:
                '${isEn ? 'Total Trip Budget' : 'Total Anggaran Trip'} (${widget.appState.profile.homeCurrency})',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(90, 42)),
            onPressed: () async {
              final parsed = double.tryParse(
                budgetCtrl.text.replaceAll(RegExp(r'[^0-9.]'), ''),
              );
              if (parsed == null || parsed <= 0) return;
              Navigator.pop(ctx);
              await widget.appState.updateActiveTrip(totalBudgetHome: parsed);
            },
            child: Text(l10n.save),
          ),
        ],
      ),
    );
  }

  void _openAddExpenseDialog(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final titleCtrl = TextEditingController();
    final localAmountCtrl = TextEditingController();
    var category = 'food';
    var expenseCurrency = widget.appState.liveRate.base;

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.addExpenseTitle,
                  style: Theme.of(ctx).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: InputDecoration(
                    labelText: l10n.expenseNameLabel,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: localAmountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: l10n.expenseAmountLabel(expenseCurrency),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: ['food', 'transit', 'stay', 'ticket', 'other']
                      .map(
                        (c) => ChoiceChip(
                          label: Text(c.toUpperCase()),
                          selected: category == c,
                          onSelected: (_) => setModalState(() => category = c),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: () async {
                    final amt = double.tryParse(localAmountCtrl.text.trim());
                    final title = titleCtrl.text.trim();
                    if (amt == null || amt <= 0 || title.isEmpty) return;
                    Navigator.pop(ctx);
                    await widget.appState.logExpense(
                      category: category,
                      title: title,
                      amountLocal: amt,
                      currencyOverride: expenseCurrency,
                    );
                  },
                  child: Text(l10n.saveExpense),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openKoinuPreview() async {
    final l10n = AppLocalizations.of(context);
    final payload = await widget.appState.buildKoinuExportPreview();
    if (!mounted) return;
    final pretty = const JsonEncoder.withIndent('  ').convert(payload);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.koinuTitle),
        content: SingleChildScrollView(
          child: SelectableText(
            pretty,
            style: const TextStyle(fontFamily: 'monospace', fontSize: 11.5),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.close),
          ),
        ],
      ),
    );
  }

  String _formatRateValue(double rate) {
    if (rate >= 1000) return _numFmt.format(rate.round());
    if (rate >= 10) return rate.toStringAsFixed(2);
    if (rate >= 1) return rate.toStringAsFixed(3);
    return rate.toStringAsFixed(5);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final state = widget.appState;
        final rate = state.liveRate;
        final summary = state.computeBudgetSummary();
        final localInput = double.tryParse(_amountCtrl.text.trim()) ?? 0;
        final convertedHome = localInput * rate.rate;
        final progress = summary.totalBudgetHome > 0
            ? (summary.totalSpentHome / summary.totalBudgetHome).clamp(0.0, 1.0)
            : 0.0;
        final filteredExpenses = _expenseFilter == 'all'
            ? state.expenses
            : state.expenses.where((e) => e.category == _expenseFilter).toList();
        final presets = _presetsForCurrency(rate.base);
        final multi = state.multiRates;
        final showcaseCodes = const ['USD', 'SGD', 'EUR', 'MYR', 'JPY', 'THB', 'KRW', 'AUD']
            .where((c) => c != rate.base)
            .toList();

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Text(l10n.walletTitle),
            actions: [
              IconButton(
                tooltip: l10n.refresh,
                onPressed: state.isLoadingRates
                    ? null
                    : () => state.fetchLiveRatePair(
                          baseCurrency: rate.base,
                          targetCurrency: rate.target,
                          forceRefresh: true,
                        ),
                icon: state.isLoadingRates
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: p.coral,
                        ),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: p.ink,
            foregroundColor: p.onInk,
            onPressed: () => _openAddExpenseDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: Text(l10n.logExpense),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              if (state.isLoadingRates) ...[
                LiveLoadingPill(label: l10n.refreshingRates),
                const SizedBox(height: 12),
              ],

              // Revamped Live Multi-Currency Converter (Free Internet Rates, Zero JPY Lock)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.liveCurrencyConverter,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: rate.isStaleFallback ? p.peachBg : p.mintBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            rate.isStaleFallback
                                ? l10n.offlineCacheBadge
                                : l10n.liveRateBadge,
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: rate.isStaleFallback
                                      ? p.peachFg
                                      : p.mintFg,
                                  fontWeight: FontWeight.w700,
                                ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Interactive Base <-> Target Currency Picker Bar
                    Row(
                      children: [
                        Expanded(
                          child: _CurrencyPickButton(
                            code: rate.base,
                            subtitle: CurrencyInfo.of(rate.base).label(isEn),
                            onTap: () => _pickCurrency(isBase: true),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Tooltip(
                            message: l10n.swapCurrencies,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(999),
                              onTap: state.isLoadingRates
                                  ? null
                                  : state.swapCurrencyPair,
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: p.coral,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: Colors.white,
                                  size: 20,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Expanded(
                          child: _CurrencyPickButton(
                            code: rate.target,
                            subtitle: CurrencyInfo.of(rate.target).label(isEn),
                            onTap: () => _pickCurrency(isBase: false),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: _amountCtrl,
                      keyboardType:
                          const TextInputType.numberWithOptions(decimal: true),
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        fillColor: p.canvas,
                        prefixText: '${CurrencyInfo.of(rate.base).symbol} ',
                        labelText: isEn
                            ? 'Amount to convert (${rate.base})'
                            : 'Jumlah konversi (${rate.base})',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: presets
                          .map(
                            (preset) => ActionChip(
                              backgroundColor: p.elevated,
                              side: BorderSide(color: p.hairline),
                              label: Text('${rate.base} $preset'),
                              onPressed: () {
                                _amountCtrl.text = preset;
                                setState(() {});
                              },
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      rate.rate <= 0
                          ? (isEn
                              ? 'Rate unavailable offline'
                              : 'Kurs tidak tersedia saat offline')
                          : '= ${_numFmt.format(convertedHome.round())} ${rate.target}',
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                color: p.coral,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      rate.rate <= 0
                          ? (isEn
                              ? 'Tap refresh above when connected.'
                              : 'Ketuk segarkan di kanan atas saat online.')
                          : '1 ${rate.base} = ${_formatRateValue(rate.rate)} ${rate.target} · ${rate.provider}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),

              // Today's Popular Live Rates Board
              if (multi != null && multi.rates.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  '${l10n.popularRates} (1 ${rate.base})',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 76,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: showcaseCodes.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 8),
                    itemBuilder: (context, idx) {
                      final code = showcaseCodes[idx];
                      final val = multi.rates[code];
                      if (val == null) return const SizedBox.shrink();
                      return InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () => state.fetchLiveRatePair(
                          baseCurrency: code,
                          targetCurrency: state.profile.homeCurrency,
                        ),
                        child: Container(
                          width: 112,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.elevated,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.hairline),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                code,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: p.coral,
                                      fontWeight: FontWeight.w800,
                                    ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                _formatRateValue(val),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .titleSmall
                                    ?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],
              const SizedBox(height: 18),

              // Trip Budget Pace Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.elevated,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            l10n.tripBudgetTitle(summary.remainingDays),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: summary.paceStatus == 'over_pace'
                                ? p.dangerBg
                                : p.mintBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            summary.paceStatus == 'over_pace'
                                ? 'OVER PACE'
                                : 'ON TRACK',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: summary.paceStatus == 'over_pace'
                                  ? p.dangerFg
                                  : p.mintFg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    LinearProgressIndicator(
                      value: progress,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(999),
                      backgroundColor: p.hairline,
                      color: summary.paceStatus == 'over_pace'
                          ? p.dangerFg
                          : p.coral,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      summary.localCurrency == summary.homeCurrency
                          ? '${l10n.remainingLabel}: ${_numFmt.format(summary.remainingBudgetHome.round())} ${summary.homeCurrency}'
                          : '${l10n.remainingLabel}: ${_numFmt.format(summary.remainingBudgetHome.round())} ${summary.homeCurrency} (~${_numFmt.format(summary.remainingBudgetLocal.round())} ${summary.localCurrency})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            '${l10n.safeDailyLabel}: ${_numFmt.format(summary.safeDailyBudgetLocal.round())} ${summary.localCurrency}/${isEn ? 'day' : 'hari'}',
                            style:
                                Theme.of(context).textTheme.bodySmall?.copyWith(
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                          ),
                        ),
                        TextButton.icon(
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            minimumSize: Size.zero,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                          ),
                          onPressed: () => _openEditBudgetDialog(context),
                          icon: const Icon(Icons.edit_outlined, size: 15),
                          label: Text(l10n.editBudget),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Smart Financial Suggestions
              Text(
                l10n.smartSuggestions,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...summary.suggestions.map(
                (s) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: s.severity == 'warning'
                        ? p.peachBg
                        : s.severity == 'saving'
                            ? p.mintBg
                            : p.skyBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title,
                          style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(s.detail,
                          style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // Expense History
              Text(
                l10n.expenseHistory,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ('all', l10n.all),
                  ('food', isEn ? 'Food' : 'Makan'),
                  ('transit', 'Transit'),
                  ('stay', isEn ? 'Stay' : 'Menginap'),
                  ('ticket', isEn ? 'Tickets' : 'Tiket'),
                ].map((pair) {
                  return ChoiceChip(
                    label: Text(pair.$2),
                    selected: _expenseFilter == pair.$1,
                    onSelected: (_) =>
                        setState(() => _expenseFilter = pair.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),

              if (filteredExpenses.isEmpty)
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: p.subtle,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: p.hairline),
                  ),
                  child: Text(l10n.noExpensesYet),
                )
              else
                ...filteredExpenses.map(
                  (e) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: p.elevated,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.hairline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: p.subtle,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: p.textPrimary,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                e.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              Text(
                                '${e.category.toUpperCase()} · ${e.pendingSync ? (isEn ? 'Saved Offline' : 'Tersimpan Offline') : (isEn ? 'Synced' : 'Tersinkron')}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${_numFmt.format(e.amountLocal.round())} ${e.currencyLocal}',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleSmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                            Text(
                              '${_numFmt.format(e.amountHome.round())} ${summary.homeCurrency}',
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                            ),
                          ],
                        ),
                        IconButton(
                          tooltip: l10n.delete,
                          visualDensity: VisualDensity.compact,
                          onPressed: () async {
                            final ok = await AppDialogs.confirm(
                              context,
                              title: l10n.confirmDeleteExpenseTitle,
                              body: l10n.confirmDeleteExpenseBody(e.title),
                              confirmLabel: l10n.delete,
                              destructive: true,
                            );
                            if (ok) await state.deleteExpense(e.id);
                          },
                          icon: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: p.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              const SizedBox(height: 20),

              // Koinu Budget Integration Readiness Card (Built Last, Honest Status)
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Cute3dAsset(
                          assetPath: NitikaraAssets.wallet3d,
                          size: 52,
                          borderRadius: 14,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                l10n.koinuTitle,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 3),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: p.peachBg,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  l10n.koinuStatusPending,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w700,
                                    color: p.peachFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      l10n.koinuSubtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: _openKoinuPreview,
                      icon: const Icon(Icons.data_object_rounded, size: 17),
                      label: Text(l10n.koinuPreviewAction),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _CurrencyPickButton extends StatelessWidget {
  const _CurrencyPickButton({
    required this.code,
    required this.subtitle,
    required this.onTap,
  });

  final String code;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Material(
      color: p.elevated,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: p.hairline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      code,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: p.textSecondary),
            ],
          ),
        ),
      ),
    );
  }
}
