import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';

class WalletKursScreen extends StatefulWidget {
  const WalletKursScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<WalletKursScreen> createState() => _WalletKursScreenState();
}

class _WalletKursScreenState extends State<WalletKursScreen> {
  final TextEditingController _amountCtrl = TextEditingController(text: '1000');
  final NumberFormat _numFmt = NumberFormat('#,##0');
  String _expenseFilter = 'all';

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _openAddExpenseDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    final localAmountCtrl = TextEditingController();
    var category = 'food';

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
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
                  'Catat Pengeluaran',
                  style: Theme.of(ctx).textTheme.headlineMedium,
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Pengeluaran (mis. Ramen)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: localAmountCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Nominal (${widget.appState.liveRate.base})',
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
                    );
                  },
                  child: const Text('Simpan Pengeluaran'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final rate = widget.appState.liveRate;
        final summary = widget.appState.computeBudgetSummary();
        final localInput = double.tryParse(_amountCtrl.text.trim()) ?? 0;
        final convertedHome = localInput * rate.rate;
        final progress = summary.totalBudgetHome > 0
            ? (summary.totalSpentHome / summary.totalBudgetHome).clamp(0.0, 1.0)
            : 0.0;
        final filteredExpenses = _expenseFilter == 'all'
            ? widget.appState.expenses
            : widget.appState.expenses
                .where((e) => e.category == _expenseFilter)
                .toList();

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(
            title: Text(l10n.walletTitle),
            actions: [
              IconButton(
                tooltip: 'Segarkan Kurs',
                onPressed: widget.appState.refreshDestinationContext,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          floatingActionButton: FloatingActionButton.extended(
            backgroundColor: AppColors.inkPrimary,
            foregroundColor: Colors.white,
            onPressed: () => _openAddExpenseDialog(context),
            icon: const Icon(Icons.add_rounded),
            label: const Text('Catat'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
            children: [
              // Live Kurs Converter Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Konverter Kurs Langsung',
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
                            color: rate.isStaleFallback
                                ? AppColors.warningBg
                                : AppColors.mintBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            rate.isStaleFallback ? 'Cache Offline' : 'Live Rate',
                            style: Theme.of(context)
                                .textTheme
                                .labelSmall
                                ?.copyWith(
                                  color: rate.isStaleFallback
                                      ? AppColors.warningFg
                                      : AppColors.mintIcon,
                                  fontWeight: FontWeight.w700,
                                ),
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
                        prefixText: '${rate.base} ',
                        labelText: 'Nominal Lokal (${rate.base})',
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: ['JPY', 'SGD', 'THB', 'MYR', 'USD', 'EUR']
                          .map(
                            (code) => ChoiceChip(
                              label: Text(code),
                              selected: rate.base == code,
                              onSelected: (_) =>
                                  widget.appState.fetchLiveRateForBase(code),
                            ),
                          )
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: ['500', '1000', '5000', '10000']
                          .map(
                            (preset) => ActionChip(
                              backgroundColor: AppColors.canvas,
                              side: const BorderSide(color: AppColors.hairline),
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
                          ? 'Kurs tidak tersedia saat offline'
                          : '= ${_numFmt.format(convertedHome.round())} ${rate.target}',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      rate.rate <= 0
                          ? 'Ketuk refresh di kanan atas saat terhubung ke internet.'
                          : '1 ${rate.base} = ${rate.rate.toStringAsFixed(2)} ${rate.target} (${rate.provider})',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Budget Pace Card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.canvas,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Anggaran Trip (${summary.remainingDays} hari tersisa)',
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
                                ? AppColors.dangerBg
                                : AppColors.mintBg,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            summary.paceStatus == 'over_pace'
                                ? 'OVER PACE'
                                : 'ON TRACK',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: summary.paceStatus == 'over_pace'
                                  ? AppColors.dangerFg
                                  : AppColors.mintIcon,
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
                      backgroundColor: AppColors.hairline,
                      color: summary.paceStatus == 'over_pace'
                          ? AppColors.dangerFg
                          : AppColors.inkPrimary,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Sisa: ${_numFmt.format(summary.remainingBudgetHome.round())} ${summary.homeCurrency} (~${_numFmt.format(summary.remainingBudgetLocal.round())} ${summary.localCurrency})',
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Batas aman harian: ${_numFmt.format(summary.safeDailyBudgetLocal.round())} ${summary.localCurrency}/hari',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // Smart Financial Suggestions
              Text(
                'Smart Suggest Keuangan',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              ...summary.suggestions.map(
                (s) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: s.severity == 'warning'
                        ? AppColors.peachBg
                        : s.severity == 'saving'
                            ? AppColors.mintBg
                            : AppColors.skyBg,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(s.title, style: Theme.of(context).textTheme.titleSmall),
                      const SizedBox(height: 4),
                      Text(s.detail, style: Theme.of(context).textTheme.bodySmall),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              Text(
                'Riwayat Pengeluaran',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ('all', 'Semua'),
                  ('food', 'Makan'),
                  ('transit', 'Transit'),
                  ('stay', 'Menginap'),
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
                    color: AppColors.subtleSurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: const Text(
                    'Belum ada catatan pengeluaran. Tekan tombol "Catat" untuk melacak pengeluaran dengan konversi kurs otomatis.',
                  ),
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
                      color: AppColors.canvas,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.hairline),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: AppColors.subtleSurface,
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: const Icon(
                            Icons.receipt_long_outlined,
                            color: AppColors.inkPrimary,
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
                                '${e.category.toUpperCase()} · ${e.pendingSync ? 'Tersimpan Offline' : 'Tersinkron'}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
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
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
