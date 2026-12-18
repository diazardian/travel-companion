import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../app/theme/app_colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../core/app_state.dart';
import '../../core/widgets/app_dialogs.dart';
import '../../core/widgets/motion_widgets.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.appState});

  final NitikaraAppState appState;

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isRegister = false;
  bool _obscurePassword = true;
  bool _submitting = false;
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  String? _localError;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitGoogle() async {
    setState(() {
      _localError = null;
      _submitting = true;
    });
    final ok = await widget.appState.signInWithGoogle();
    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      context.go(widget.appState.isCalibrated ? '/home' : '/calibration');
    } else {
      setState(() => _localError = widget.appState.authError);
    }
  }

  Future<void> _submitEmail() async {
    final l10n = AppLocalizations.of(context);
    final email = _emailCtrl.text.trim();
    final password = _passwordCtrl.text;
    final name = _nameCtrl.text.trim();

    if (email.isEmpty || !email.contains('@')) {
      setState(() => _localError = l10n.invalidEmail);
      return;
    }
    if (password.length < 6) {
      setState(() => _localError = l10n.invalidPassword);
      return;
    }
    if (_isRegister && name.length < 2) {
      setState(() => _localError = l10n.invalidName);
      return;
    }

    setState(() {
      _localError = null;
      _submitting = true;
    });
    final ok = _isRegister
        ? await widget.appState.registerWithEmail(
            fullName: name,
            email: email,
            password: password,
          )
        : await widget.appState.signInWithEmail(
            email: email,
            password: password,
          );

    if (!mounted) return;
    setState(() => _submitting = false);
    if (ok) {
      context.go(widget.appState.isCalibrated ? '/home' : '/calibration');
    } else {
      setState(() => _localError = widget.appState.authError);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final p = context.palette;

    return ListenableBuilder(
      listenable: widget.appState,
      builder: (context, _) {
        final busy = _submitting;
        final lang = widget.appState.profile.preferredLang;
        return Scaffold(
          backgroundColor: p.canvas,
          body: SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: StaggeredEntrance(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const NitikaraLogoMark(size: 42, borderRadius: 12),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                l10n.appName,
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                            ),
                            SegmentedButton<String>(
                              showSelectedIcon: false,
                              style: const ButtonStyle(
                                visualDensity: VisualDensity.compact,
                              ),
                              segments: const [
                                ButtonSegment(value: 'id', label: Text('ID')),
                                ButtonSegment(value: 'en', label: Text('EN')),
                              ],
                              selected: {lang},
                              onSelectionChanged: (set) =>
                                  widget.appState.updateLanguage(set.first),
                            ),
                          ],
                        ),
                        const SizedBox(height: 24),
                        Text(
                          _isRegister ? l10n.registerTitle : l10n.signInTitle,
                          style: Theme.of(context).textTheme.displaySmall,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          l10n.authSubtitle,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        const SizedBox(height: 24),
                        OutlinedButton(
                          onPressed: busy ? null : _submitGoogle,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.g_mobiledata_rounded,
                                size: 28,
                                color: p.coral,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.continueWithGoogle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(context).textTheme.titleSmall,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            const Expanded(child: Divider()),
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(horizontal: 12),
                              child: Text(
                                l10n.orUseEmail,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ),
                            const Expanded(child: Divider()),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: p.subtle,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: p.hairline),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: _ModeTab(
                                  label: l10n.signInTab,
                                  selected: !_isRegister,
                                  onTap: busy
                                      ? null
                                      : () => setState(() {
                                            _isRegister = false;
                                            _localError = null;
                                          }),
                                ),
                              ),
                              Expanded(
                                child: _ModeTab(
                                  label: l10n.registerTab,
                                  selected: _isRegister,
                                  onTap: busy
                                      ? null
                                      : () => setState(() {
                                            _isRegister = true;
                                            _localError = null;
                                          }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (_localError != null) ...[
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: p.dangerBg,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              _localError!,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodySmall
                                  ?.copyWith(color: p.dangerFg),
                            ),
                          ),
                          const SizedBox(height: 12),
                        ],
                        if (_isRegister) ...[
                          TextField(
                            controller: _nameCtrl,
                            textInputAction: TextInputAction.next,
                            decoration:
                                InputDecoration(labelText: l10n.fullNameLabel),
                          ),
                          const SizedBox(height: 12),
                        ],
                        TextField(
                          controller: _emailCtrl,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          decoration:
                              InputDecoration(labelText: l10n.emailLabel),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _passwordCtrl,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => busy ? null : _submitEmail(),
                          decoration: InputDecoration(
                            labelText: l10n.passwordLabel,
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? 'Show' : 'Hide',
                              onPressed: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                              ),
                              icon: Icon(
                                _obscurePassword
                                    ? Icons.visibility_outlined
                                    : Icons.visibility_off_outlined,
                                color: p.textMuted,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        LoadingElevatedButton(
                          isLoading: busy,
                          label: _isRegister
                              ? l10n.registerAction
                              : l10n.signInAction,
                          loadingLabel: l10n.loading,
                          onPressed: _submitEmail,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 44,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? p.elevated : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          border: selected ? Border.all(color: p.hairline) : null,
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.titleSmall?.copyWith(
                fontSize: 14,
                color: selected ? p.textPrimary : p.textSecondary,
              ),
        ),
      ),
    );
  }
}
