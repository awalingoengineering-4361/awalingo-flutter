import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../features/relaunch/relaunch_campaign.dart';

class RelaunchGiftPrompt extends StatefulWidget {
  final String userId;
  final VoidCallback onAward;
  final VoidCallback onPlay;

  const RelaunchGiftPrompt({
    super.key,
    required this.userId,
    required this.onAward,
    required this.onPlay,
  });

  @override
  State<RelaunchGiftPrompt> createState() => _RelaunchGiftPromptState();
}

class _RelaunchGiftPromptState extends State<RelaunchGiftPrompt>
    with WidgetsBindingObserver {
  static final _seen = <String>{};
  final _repository = RelaunchRepository(Supabase.instance.client);
  final _status = ValueNotifier<CampaignStatus?>(null);
  Timer? _refreshTimer;
  bool _dialogOpen = false;
  int _generation = 0;

  bool get _isCurrent =>
      mounted && _repository.client.auth.currentUser?.id == widget.userId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => unawaited(_refresh()));
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _refreshTimer?.cancel();
    _status.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (!_isCurrent) return;
    final generation = ++_generation;
    try {
      final status = await _repository.readStatus();
      if (!mounted || !_isCurrent || generation != _generation) return;
      final claimedElsewhere =
          _status.value?.state == CampaignState.eligible &&
          status.state == CampaignState.claimed;
      _status.value = status;
      if (claimedElsewhere) widget.onAward();
      _refreshTimer?.cancel();
      if (status.state == CampaignState.eligible) {
        final remaining = status.closesAt?.difference(DateTime.now());
        const minute = Duration(minutes: 1);
        final delay =
            remaining == null || remaining.isNegative || remaining > minute
            ? minute
            : remaining;
        _refreshTimer = Timer(delay, () => unawaited(_refresh()));
        if (!_seen.contains(widget.userId) &&
            ModalRoute.of(context)?.isCurrent == true) {
          unawaited(_showOffer());
        }
      }
    } catch (_) {
      if (!mounted || !_isCurrent || generation != _generation) return;
      _refreshTimer?.cancel();
      _refreshTimer = Timer(
        const Duration(minutes: 1),
        () => unawaited(_refresh()),
      );
    }
  }

  Future<void> _showOffer() async {
    final status = _status.value;
    if (!_isCurrent || _dialogOpen || status?.state != CampaignState.eligible) {
      return;
    }
    final animateIntro = _seen.add(widget.userId);
    _dialogOpen = true;
    final play = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _GiftDialog(
        initialStatus: status!,
        animateIntro: animateIntro,
        claim: _claim,
      ),
    );
    if (!_isCurrent) return;
    _dialogOpen = false;
    if (play == true) widget.onPlay();
    unawaited(_refresh());
  }

  Future<bool> _claim() async {
    if (!_isCurrent) throw const FormatException('Account changed');
    final result = await _repository.claim();
    if (!_isCurrent) throw const FormatException('Account changed');
    _generation++;
    _status.value = result.status;
    widget.onAward();
    return result.awarded;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<CampaignStatus?>(
      valueListenable: _status,
      builder: (context, status, _) {
        if (status?.state != CampaignState.eligible) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: OutlinedButton.icon(
            onPressed: _showOffer,
            icon: const Icon(Icons.card_giftcard),
            label: const Text('Claim 20 free Cowries'),
          ),
        );
      },
    );
  }
}

class _GiftDialog extends StatefulWidget {
  final CampaignStatus initialStatus;
  final bool animateIntro;
  final Future<bool> Function() claim;

  const _GiftDialog({
    required this.initialStatus,
    required this.animateIntro,
    required this.claim,
  });

  @override
  State<_GiftDialog> createState() => _GiftDialogState();
}

class _GiftDialogState extends State<_GiftDialog>
    with TickerProviderStateMixin {
  late final _intro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 820),
  );
  late final _success = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 300),
  );
  bool _started = false;
  bool _pending = false;
  bool _claimed = false;
  bool _closed = false;
  bool _failed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (widget.animateIntro && !MediaQuery.disableAnimationsOf(context)) {
      _intro.forward();
    } else {
      _intro.value = 1;
    }
  }

  @override
  void dispose() {
    _intro.dispose();
    _success.dispose();
    super.dispose();
  }

  Future<void> _claim() async {
    if (_pending || _claimed || _closed) return;
    _intro.value = 1;
    setState(() {
      _pending = true;
      _failed = false;
    });
    try {
      final awarded = await widget.claim();
      if (!mounted) return;
      setState(() => _claimed = true);
      if (awarded && !MediaQuery.disableAnimationsOf(context)) {
        _success.forward();
      }
    } on PostgrestException catch (error) {
      if (!mounted) return;
      setState(() {
        _closed = error.message == 'CAMPAIGN_NOT_OPEN';
        _failed = !_closed;
      });
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    } finally {
      if (mounted) setState(() => _pending = false);
    }
  }

  double _phase(int start, int end) =>
      ((_intro.value * 820 - start) / (end - start)).clamp(0, 1).toDouble();

  double _pulse(double phase) => 1 - (phase * 2 - 1).abs();

  Widget _art() {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return AnimatedBuilder(
      animation: Listenable.merge([_intro, _success]),
      builder: (context, _) {
        final entry = Curves.easeOut.transform(_phase(0, 240));
        return Transform.translate(
          offset: Offset(0, 8 * (1 - entry)),
          child: Transform.scale(
            scale: 1 + 0.04 * _pulse(_success.value),
            child: Opacity(
              opacity: .35 + .65 * entry,
              child: Semantics(
                image: true,
                label: 'Treasure chest filled with Cowries',
                child: AspectRatio(
                  aspectRatio: 340 / 295,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final (name, opacity) in [
                        ('chest', 1.0),
                        ('sparkle-top', 1 - .7 * _pulse(_phase(240, 500))),
                        ('sparkle-left', 1 - .7 * _pulse(_phase(340, 600))),
                      ])
                        Opacity(
                          opacity: opacity,
                          child: Image.asset(
                            'assets/onboarding/relaunch-$name.png',
                            color: dark ? Colors.white : null,
                            colorBlendMode: BlendMode.srcIn,
                            excludeFromSemantics: true,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final deadline = widget.initialStatus.closesAt?.toLocal();
    final localizations = MaterialLocalizations.of(context);
    final dateLabel = deadline == null
        ? null
        : '${localizations.formatMediumDate(deadline)} ${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(deadline))} ${deadline.timeZoneName}';
    final theme = Theme.of(context);
    final title = _claimed
        ? '20 Cowries added'
        : _closed
        ? 'This offer has ended'
        : 'Claim 20 free Cowries';
    return PopScope(
      canPop: !_pending,
      child: Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.topRight,
                  child: IconButton(
                    tooltip: 'Close',
                    onPressed: _pending
                        ? null
                        : () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 280),
                          child: _art(),
                        ),
                        const SizedBox(height: 16),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            title,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.headlineSmall,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _claimed
                              ? 'You’re ready to try AwaQuiz.'
                              : _closed
                              ? 'You can still explore AwaQuiz.'
                              : 'Use your gift to try a beginner AwaQuiz.',
                          textAlign: TextAlign.center,
                        ),
                        if (!_claimed && !_closed && dateLabel != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Closes $dateLabel',
                              textAlign: TextAlign.center,
                            ),
                          ),
                        if (_failed)
                          Semantics(
                            liveRegion: true,
                            child: const Text(
                              'We couldn’t confirm your claim. Please try again.',
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: _intro,
                  builder: (context, child) => Transform.scale(
                    scale: 1 + .02 * _pulse(_phase(540, 820)),
                    child: child,
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.card_giftcard),
                      onPressed: _pending
                          ? null
                          : _claimed || _closed
                          ? () => Navigator.of(context).pop(_claimed)
                          : _claim,
                      label: Text(
                        _claimed
                            ? 'Play AwaQuiz'
                            : _closed
                            ? 'Back to AwaQuiz'
                            : _pending
                            ? 'Claiming…'
                            : 'Claim Now',
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
