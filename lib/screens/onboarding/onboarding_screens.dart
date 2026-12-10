import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../services/onboarding_prefs.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_widgets.dart';

class Onboarding1Screen extends StatelessWidget {
  const Onboarding1Screen({super.key});

  @override
  Widget build(BuildContext context) => const _OnboardingScreen(
    title: 'Test Your Knowledge',
    subtitle:
        'Take a quick fun quiz in your mother tongue and prove how much you know the language.',
    illustration: _OnboardingArt(name: 'quiz', width: 355, height: 355),
    step: 1,
    copyWidth: 340,
    nextRoute: '/onboarding4',
  );
}

class Onboarding4Screen extends StatelessWidget {
  const Onboarding4Screen({super.key});

  @override
  Widget build(BuildContext context) => const _OnboardingScreen(
    title: 'Curate Your Mother Tongue',
    subtitle:
        'Join over 2000 users suggesting words, voting and preserving African languages.',
    illustration: _CurationArtwork(),
    step: 2,
    copyWidth: 309,
    nextRoute: '/onboarding5',
  );
}

class Onboarding5Screen extends StatelessWidget {
  const Onboarding5Screen({super.key});

  @override
  Widget build(BuildContext context) => const _OnboardingScreen(
    title: 'Made By You For The World',
    subtitle:
        'Fun quizzes and a modern living dictionary based on words you vote for. Every suggestion and vote shapes your mother tongue.',
    illustration: _OnboardingArt(
      name: 'dictionary',
      width: 354.08,
      height: 340,
    ),
    step: 3,
    copyWidth: 382,
  );
}

class _OnboardingScreen extends StatelessWidget {
  const _OnboardingScreen({
    required this.title,
    required this.subtitle,
    required this.illustration,
    required this.step,
    required this.copyWidth,
    this.nextRoute,
  });

  final String title;
  final String subtitle;
  final Widget illustration;
  final int step;
  final double copyWidth;
  final String? nextRoute;

  Future<void> _finish(BuildContext context) async {
    await OnboardingPrefs.markSeen();
    if (!context.mounted || ModalRoute.of(context)?.isCurrent != true) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/signin', (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final next = nextRoute;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, viewport) {
            final spacingScale = (viewport.maxHeight / 850).clamp(0.35, 1.0);
            final copyHeight = step == 1 ? 90.0 : 112.0;
            final dotGap = 38 * spacingScale;
            final buttonGap = 94 * spacingScale;
            final bottomPadding = 24 * spacingScale;
            final availableArtHeight =
                viewport.maxHeight -
                (copyHeight + dotGap + 8 + buttonGap + 56 + bottomPadding);
            final artHeight = math.min(
              viewport.maxHeight * 0.60,
              math.max(availableArtHeight, viewport.maxHeight * 0.35),
            );

            return SingleChildScrollView(
              padding: EdgeInsets.only(bottom: bottomPadding),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 430),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SizedBox(
                          height: artHeight,
                          child: Align(
                            alignment: const Alignment(0, 0.25),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: illustration,
                            ),
                          ),
                        ),
                        ConstrainedBox(
                          constraints: BoxConstraints(minHeight: copyHeight),
                          child: Column(
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  title,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Parkinsans',
                                    fontSize: 26,
                                    fontWeight: FontWeight.w500,
                                    height: 1.4,
                                    letterSpacing: -0.5,
                                    color: AppColors.foreground,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: copyWidth,
                                ),
                                child: Text(
                                  subtitle,
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontFamily: 'Metropolis',
                                    fontSize: 15,
                                    height: 1.4,
                                    color: AppColors.foreground80,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: dotGap),
                        Center(
                          child: SvgPicture.asset(
                            'assets/onboarding/progress-$step.svg',
                            width: 86,
                            height: 8,
                            semanticsLabel: 'Step $step of 3',
                          ),
                        ),
                        SizedBox(height: buttonGap),
                        if (next == null)
                          _OnboardingPrimaryButton(
                            label: 'Continue',
                            onPressed: () => _finish(context),
                          )
                        else
                          Row(
                            children: [
                              Expanded(
                                child: AppButton(
                                  label: 'Skip',
                                  outlined: true,
                                  onPressed: () => _finish(context),
                                ),
                              ),
                              const SizedBox(width: 24),
                              Expanded(
                                child: _OnboardingPrimaryButton(
                                  label: 'Next',
                                  onPressed: () =>
                                      Navigator.of(context).pushNamed(next),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _OnboardingPrimaryButton extends StatelessWidget {
  const _OnboardingPrimaryButton({
    required this.label,
    required this.onPressed,
  });

  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(28),
      boxShadow: const [
        BoxShadow(
          color: Color(0x26000000),
          blurRadius: 32.3,
          spreadRadius: -1,
          offset: Offset(0, 3),
        ),
      ],
    ),
    child: AppButton(label: label, onPressed: onPressed),
  );
}

class _OnboardingArt extends StatelessWidget {
  const _OnboardingArt({
    required this.name,
    required this.width,
    required this.height,
  });

  final String name;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    'assets/onboarding/$name.svg',
    width: width,
    height: height,
    excludeFromSemantics: true,
  );
}

class _CurationArtwork extends StatelessWidget {
  const _CurationArtwork();

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      const _OnboardingArt(name: 'curate', width: 346.942, height: 340),
      Positioned(
        // The speech-bubble details are a separate, rotated layer in Figma.
        left: 136,
        top: 101,
        child: Transform.rotate(
          angle: 21.95 * math.pi / 180,
          child: const _OnboardingArt(
            name: 'curate-accent',
            width: 49.0112,
            height: 48.8913,
          ),
        ),
      ),
    ],
  );
}
