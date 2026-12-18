import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/theme/app_colors.dart';
import '../../../domain/models/companion_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/motion_widgets.dart';

class CompanionScreen extends StatefulWidget {
  const CompanionScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<CompanionScreen> createState() => _CompanionScreenState();
}

class _CompanionScreenState extends State<CompanionScreen> {
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollCtrl = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<String> _buildQuickPrompts(NitikaraAppState state, bool isEn) {
    final city = state.rulesCheck.detectedCity;
    if (state.isTravelMode) {
      return isEn
          ? [
              'I am hungry now near my stay',
              'Spontaneous fun ideas in $city',
              'What is next on my itinerary?',
              'Top local rules I should remember',
            ]
          : [
              'Lagi lapar, makan enak dekat sini?',
              'Ide hiburan spontan di $city',
              'Agenda berikutnya di itinerary apa?',
              'Pantangan lokal paling penting di sini?',
            ];
    }
    return isEn
        ? [
            'Build a 3-day itinerary for $city',
            'Budget tips for my remaining trip',
            'Best neighborhood to stay in $city',
            'Review my tickets and trip readiness',
          ]
        : [
            'Buatkan itinerary 3 hari di $city',
            'Makan malam hemat dekat homestay',
            'Rekomendasi area menginap di $city',
            'Cek kesiapan tiket dan budget tripku',
          ];
  }

  Future<void> _send(String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || widget.appState.isLoadingCompanion) return;
    _controller.clear();
    await widget.appState.askCompanion(trimmed);
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent + 160,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _toggleMic() async {
    final l10n = AppLocalizations.of(context);
    final voice = widget.appState.voiceService;
    if (voice.isListening) {
      await voice.stopListening();
      return;
    }
    final ok = await voice.startListening(
      lang: widget.appState.profile.preferredLang,
      onResult: (spoken) {
        if (!mounted) return;
        _controller.text = spoken;
        _send(spoken);
      },
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.aiVoiceUnavailable)),
      );
    }
  }

  Future<void> _confirmClearChat() async {
    final l10n = AppLocalizations.of(context);
    final ok = await AppDialogs.confirm(
      context,
      title: l10n.confirmClearChatTitle,
      body: l10n.confirmClearChatBody,
      confirmLabel: l10n.delete,
      destructive: true,
    );
    if (ok) {
      await widget.appState.clearCompanionChat();
    }
  }

  Future<void> _handleActionCardTap(AiActionCard card) async {
    final l10n = AppLocalizations.of(context);
    if (card.type == 'itinerary_plan' && card.itineraryItems.isNotEmpty) {
      final ok = await AppDialogs.confirm(
        context,
        title: l10n.confirmApplyPlanTitle,
        body: l10n.confirmApplyPlanBody(card.itineraryItems.length),
        assetPath: NitikaraAssets.itinerary3d,
      );
      if (!ok || !mounted) return;
      await widget.appState.addItineraryItems(card.itineraryItems);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.planAppliedSuccess)),
        );
      }
      return;
    }

    if (card.type == 'rule_alert') {
      context.push('/rules');
      return;
    }

    if (card.lat != null && card.lng != null) {
      widget.appState.queueTransitDestination(
        name: card.title,
        lat: card.lat!,
        lng: card.lng!,
      );
      context.go('/transit');
      return;
    }

    if (card.url != null && card.url!.isNotEmpty) {
      final uri = Uri.tryParse(card.url!);
      if (uri != null) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isEn = Localizations.localeOf(context).languageCode == 'en';

    return ListenableBuilder(
      listenable: Listenable.merge([
        widget.appState,
        widget.appState.voiceService,
      ]),
      builder: (context, _) {
        final state = widget.appState;
        final voice = state.voiceService;
        final anchor = state.primaryStay;
        final budget = state.computeBudgetSummary();
        final messages = state.chatMessages;
        final quickPrompts = _buildQuickPrompts(state, isEn);

        return Scaffold(
          backgroundColor: p.canvas,
          appBar: AppBar(
            title: Row(
              children: [
                const Cute3dAsset(
                  assetPath: NitikaraAssets.companion3d,
                  size: 34,
                  borderRadius: 10,
                  padding: 2,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.companionTitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      Text(
                        '${state.isTravelMode ? l10n.modeTravel : l10n.modePlanning} · ${state.profile.preferredLang.toUpperCase()} Voice',
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                  ),
                ),
              ],
            ),
            actions: [
              Tooltip(
                message: l10n.aiVoiceAutoSpeak,
                child: IconButton(
                  onPressed: () => state.setVoiceAutoSpeak(!voice.autoSpeak),
                  icon: Icon(
                    voice.autoSpeak
                        ? Icons.volume_up_rounded
                        : Icons.volume_off_outlined,
                    color: voice.autoSpeak ? p.coral : p.textMuted,
                  ),
                ),
              ),
              if (messages.isNotEmpty)
                IconButton(
                  tooltip: l10n.clearChat,
                  onPressed: _confirmClearChat,
                  icon: Icon(Icons.delete_outline_rounded, color: p.textMuted),
                ),
            ],
          ),
          body: Column(
            children: [
              // Rich Live Trip Context Strip
              Container(
                width: double.infinity,
                margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: p.subtle,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.hairline),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.home_work_outlined,
                      size: 18,
                      color: p.coral,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        '${anchor?.name ?? state.rulesCheck.detectedCity} · ${state.itinerary.length} ${isEn ? 'stops' : 'agenda'} · ${budget.safeDailyBudgetLocal.round()} ${budget.localCurrency}/${isEn ? 'day' : 'hari'}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: p.textPrimary,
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

              // Dynamic Context Quick Prompt Chips
              SizedBox(
                height: 48,
                child: ListView.separated(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
                  scrollDirection: Axis.horizontal,
                  itemCount: quickPrompts.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (context, i) => ActionChip(
                    backgroundColor: p.subtle,
                    side: BorderSide(color: p.hairline),
                    label: Text(
                      quickPrompts[i],
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    onPressed: state.isLoadingCompanion
                        ? null
                        : () => _send(quickPrompts[i]),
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
                              const Cute3dAsset(
                                assetPath: NitikaraAssets.companion3d,
                                size: 94,
                                borderRadius: 26,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                isEn
                                    ? 'Hey! I am your Nitikara Travel Buddy'
                                    : 'Hai! Aku Nitikara, Teman Jalanmu',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isEn
                                    ? 'Ask me anything about your flights, hotel anchor, itinerary, budget, spontaneous food spots, or tap the mic to talk in English or Indonesian.'
                                    : 'Tanya apa saja soal tiket, Stay Anchor, itinerary, budget, cari makan spontan, atau ketuk mikrofon untuk ngobrol langsung pakai suara Indonesia atau Inggris.',
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                        itemCount: messages.length,
                        itemBuilder: (context, idx) {
                          final msg = messages[idx];
                          final isSpeakingThis =
                              voice.isSpeaking && voice.speakingMessageId == msg.id;
                          return StaggeredEntrance(
                            index: idx,
                            slideOffset: 8,
                            child: _MessageBubble(
                              message: msg,
                              isSpeaking: isSpeakingThis,
                              onSpeakToggle: () => voice.speak(
                                messageId: msg.id,
                                text: msg.content,
                                lang: state.profile.preferredLang,
                              ),
                              onTapActionCard: _handleActionCardTap,
                            ),
                          );
                        },
                      ),
              ),

              if (state.companionError != null)
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: p.dangerBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    state.companionError!,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: p.dangerFg),
                  ),
                ),

              if (voice.isListening)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: p.coralSoft,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.coral),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.graphic_eq_rounded, color: p.coral, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            voice.partialTranscript.isNotEmpty
                                ? voice.partialTranscript
                                : l10n.aiListening(
                                    state.profile.preferredLang.toUpperCase(),
                                  ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context)
                                .textTheme
                                .bodySmall
                                ?.copyWith(
                                  color: p.coral,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ),
                        TextButton(
                          onPressed: voice.stopListening,
                          child: Text(l10n.done),
                        ),
                      ],
                    ),
                  ),
                ),

              if (state.isLoadingCompanion)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
                  child: LiveLoadingPill(label: l10n.aiThinking),
                ),

              // Input Composer Bar with Voice Mic + Send
              DecoratedBox(
                decoration: BoxDecoration(
                  color: p.canvas,
                  border: Border(top: BorderSide(color: p.hairline)),
                ),
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: Material(
                            color: voice.isListening ? p.coral : p.subtle,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: BorderSide(
                                color: voice.isListening ? p.coral : p.hairline,
                              ),
                            ),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: _toggleMic,
                              child: Icon(
                                voice.isListening
                                    ? Icons.stop_rounded
                                    : Icons.mic_none_rounded,
                                color: voice.isListening
                                    ? Colors.white
                                    : p.textPrimary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            textInputAction: TextInputAction.send,
                            onSubmitted: _send,
                            decoration: InputDecoration(
                              hintText: l10n.aiInputHint,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: state.isLoadingCompanion
                                ? null
                                : () => _send(_controller.text),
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
  const _MessageBubble({
    required this.message,
    required this.isSpeaking,
    required this.onSpeakToggle,
    required this.onTapActionCard,
  });

  final CompanionMessage message;
  final bool isSpeaking;
  final VoidCallback onSpeakToggle;
  final ValueChanged<AiActionCard> onTapActionCard;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;
    final isUser = message.role == 'user';

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: const BoxConstraints(maxWidth: 332),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isUser ? p.ink : p.subtle,
          borderRadius: BorderRadius.circular(18),
          border: isUser ? null : Border.all(color: p.hairline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isUser) ...[
              Row(
                children: [
                  Text(
                    message.mode == 'gemini' ? 'Nitikara AI' : 'Offline Guide',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                          color:
                              message.mode == 'gemini' ? p.mintFg : p.peachFg,
                        ),
                  ),
                  const Spacer(),
                  InkWell(
                    borderRadius: BorderRadius.circular(999),
                    onTap: onSpeakToggle,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isSpeaking
                                ? Icons.stop_circle_outlined
                                : Icons.volume_up_outlined,
                            size: 16,
                            color: isSpeaking ? p.coral : p.textSecondary,
                          ),
                          if (isSpeaking) ...[
                            const SizedBox(width: 4),
                            Text(
                              l10n.aiSpeaking,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                color: p.coral,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
            ],
            Text(
              message.content,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: isUser ? p.onInk : p.textPrimary,
                  ),
            ),
            if (message.actionCards.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...message.actionCards.map(
                (card) => Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Material(
                    color: p.elevated,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: card.type == 'itinerary_plan'
                            ? p.coral
                            : p.hairline,
                      ),
                    ),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () => onTapActionCard(card),
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (card.badge != null) ...[
                              Text(
                                card.badge!,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: p.coral,
                                ),
                              ),
                              const SizedBox(height: 2),
                            ],
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    card.title,
                                    style:
                                        Theme.of(context).textTheme.titleSmall,
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  size: 18,
                                  color: p.textSecondary,
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              card.subtitle,
                              style: Theme.of(context).textTheme.bodySmall,
                            ),
                            if (card.type == 'itinerary_plan' &&
                                card.itineraryItems.isNotEmpty) ...[
                              const SizedBox(height: 8),
                              FilledButton(
                                style: FilledButton.styleFrom(
                                  minimumSize: const Size.fromHeight(38),
                                ),
                                onPressed: () => onTapActionCard(card),
                                child: Text(l10n.applyPlanAction),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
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
