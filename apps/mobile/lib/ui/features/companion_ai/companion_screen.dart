import 'package:flutter/material.dart';
import '../../../app/theme/app_colors.dart';
import '../../../domain/models/companion_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/motion_widgets.dart';

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final TextEditingController _controller = TextEditingController();

  static const _quickPrompts = [
    'Makan malam hemat dekat homestay',
    'Cara naik JR dari penginapanku',
    'Saran hemat untuk sisa hari trip',
    'Apa pantangan paling penting di sini?',
  ];

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;
    _controller.clear();
    await widget.appState.askCompanion(trimmed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final anchor = widget.appState.primaryStay;
        final budget = widget.appState.computeBudgetSummary();
        final messages = widget.appState.chatMessages;

        return Scaffold(
          backgroundColor: AppColors.canvas,
          appBar: AppBar(title: Text(l10n.companionTitle)),
          body: Column(
            children: [
              // Pinned Context Strip
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppColors.subtleSurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppColors.hairline),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.home_work_outlined,
                      size: 18,
                      color: AppColors.coralAccent,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${anchor?.name ?? widget.appState.rulesCheck.detectedCity} · Aman ${budget.safeDailyBudgetLocal.round()} ${budget.localCurrency}/hari',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                      ),
                    ),
                  ],
                ),
              ),

              // Quick Prompt Chips
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  scrollDirection: Axis.horizontal,
                  itemCount: _quickPrompts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => ActionChip(
                    backgroundColor: AppColors.subtleSurface,
                    side: const BorderSide(color: AppColors.hairline),
                    label: Text(
                      _quickPrompts[i],
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: AppColors.inkPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    onPressed: () => _send(_quickPrompts[i]),
                  ),
                ),
              ),

              Expanded(
                child: messages.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 56,
                                height: 56,
                                decoration: BoxDecoration(
                                  color: AppColors.subtleSurface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: AppColors.hairline),
                                ),
                                child: const Icon(
                                  Icons.auto_awesome_outlined,
                                  size: 28,
                                  color: AppColors.coralAccent,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'Asisten Travel Kontekstual',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Tanyakan rute kereta, ide wisata dekat ${anchor?.name ?? 'homestaymu'}, atau tips hemat harian.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                        itemCount: messages.length,
                        itemBuilder: (context, idx) => StaggeredEntrance(
                          index: idx,
                          slideOffset: 8,
                          child: _MessageBubble(message: messages[idx]),
                        ),
                      ),
              ),

              if (widget.appState.companionError != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Gagal terhubung ke Gemini AI: ${widget.appState.companionError}',
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: AppColors.dangerFg),
                  ),
                ),

              if (widget.appState.isBusy)
                const LinearProgressIndicator(
                  color: AppColors.inkPrimary,
                  backgroundColor: AppColors.hairline,
                ),

              // Input Composer Bar
              DecoratedBox(
                decoration: const BoxDecoration(
                  color: AppColors.canvas,
                  border: Border(top: BorderSide(color: AppColors.hairline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _send,
                            decoration: const InputDecoration(
                              hintText: 'Tanya Nitikara AI...',
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: () => _send(_controller.text),
                            child: const Icon(Icons.send_rounded, size: 20),
                          ),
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
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message});

  final CompanionMessage message;

  @override
  Widget build(BuildContext context) {
    final isUser = message.role == 'user';
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 320),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? AppColors.inkPrimary : AppColors.subtleSurface,
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: AppColors.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Text(
                message.mode == 'gemini' ? 'Gemini Live' : 'Mode Offline',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: message.mode == 'gemini'
                          ? AppColors.mintIcon
                          : AppColors.warningFg,
                    ),
              ),
              const SizedBox(height: 4),
            ],
            Text(
              message.content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isUser ? Colors.white : AppColors.textPrimary,
                  ),
            ),
            if (message.actionCards.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...message.actionCards.map(
                (card) => Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.canvas,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: AppColors.hairline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (card.badge != null) ...[
                        Text(
                          card.badge!,
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: AppColors.coralAccent,
                          ),
                        ),
                        const SizedBox(height: 2),
                      ],
                      Text(
                        card.title,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        card.subtitle,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
