import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../staging/staging_sign_in.dart';
import 'observer_entry.dart';

class LandingPage extends StatefulWidget {
  const LandingPage({super.key, this.accountEnabled = false});

  final bool accountEnabled;

  @override
  State<LandingPage> createState() => _LandingPageState();
}

class _LandingPageState extends State<LandingPage> with WidgetsBindingObserver {
  bool paused = false;
  late bool foreground;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    foreground =
        WidgetsBinding.instance.lifecycleState == null ||
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (foreground != active) setState(() => foreground = active);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    final visible =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled &&
        foreground;
    final scene = Stack(
      fit: StackFit.expand,
      children: [
        Semantics(
          image: true,
          label:
              'An observer on a mountain ridge adjusts a telescope beneath the Milky Way.',
          child: ClipRect(
            child: Stack(
              fit: StackFit.expand,
              children: [
                const Image(
                  image: AssetImage('assets/landing/observatory-still.webp'),
                  fit: BoxFit.cover,
                  alignment: Alignment(0, .32),
                  excludeFromSemantics: true,
                ),
                if (!reduceMotion)
                  TickerMode(
                    enabled: visible && !paused,
                    child: Image.asset(
                      'assets/landing/observatory.webp',
                      fit: BoxFit.cover,
                      alignment: const Alignment(0, .32),
                      excludeFromSemantics: true,
                      errorBuilder: (_, _, _) => const SizedBox.shrink(),
                    ),
                  ),
              ],
            ),
          ),
        ),
        const IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x22040408),
                  Colors.transparent,
                  Colors.transparent,
                  Color(0xff080808),
                ],
                stops: [0, .18, .86, 1],
              ),
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: Align(
            alignment: Alignment.topCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 10, 14, 0),
              child: Row(
                children: [
                  const ExcludeSemantics(
                    child: Image(
                      image: AssetImage('assets/brand/astrogaze-mark.png'),
                      width: 26,
                      height: 26,
                      excludeFromSemantics: true,
                    ),
                  ),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'AstroGaze',
                      style: TextStyle(
                        color: Color(0xfff5f3ed),
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.w700,
                        fontSize: 21,
                        letterSpacing: -.9,
                      ),
                    ),
                  ),
                  if (!reduceMotion)
                    IconButton(
                      tooltip: paused ? 'Play scene' : 'Pause scene',
                      onPressed: () => setState(() => paused = !paused),
                      icon: Icon(
                        paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        size: 19,
                      ),
                      style: IconButton.styleFrom(
                        foregroundColor: const Color(0xffedece6),
                        backgroundColor: const Color(0x8a0b1119),
                        side: const BorderSide(color: Color(0x4affffff)),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final split = box.maxWidth >= 700 && box.maxWidth > box.maxHeight;
          if (split) {
            return Row(
              children: [
                Expanded(flex: 6, child: scene),
                Expanded(
                  flex: 5,
                  child: SafeArea(
                    left: false,
                    child: SingleChildScrollView(
                      child: _Invitation(accountEnabled: widget.accountEnabled),
                    ),
                  ),
                ),
              ],
            );
          }
          return CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: SizedBox(
                  height: math.max(
                    245,
                    math.min(box.maxWidth * 1.48, box.maxHeight * .605),
                  ),
                  child: scene,
                ),
              ),
              SliverFillRemaining(
                hasScrollBody: false,
                child: SafeArea(
                  top: false,
                  child: Align(
                    alignment: Alignment.center,
                    child: _Invitation(accountEnabled: widget.accountEnabled),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _Invitation extends StatelessWidget {
  const _Invitation({required this.accountEnabled});

  final bool accountEnabled;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 540),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          width < 360 ? 21 : 28,
          12,
          width < 360 ? 21 : 28,
          8,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                'The night is yours to discover.',
                style: TextStyle(
                  fontFamily: 'Manrope',
                  fontWeight: FontWeight.w700,
                  fontSize: width < 360 ? 37 : 43,
                  height: 1.06,
                  letterSpacing: -1.8,
                  color: const Color(0xfff3f0e8),
                ),
              ),
            ),
            const SizedBox(height: 14),
            const Text(
              'Find your skies. Plan your night. Explore beyond.',
              style: TextStyle(
                fontFamily: 'Manrope',
                color: Color(0xffc3c3c1),
                height: 1.5,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 25),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xffedeadf),
                foregroundColor: const Color(0xff101318),
                shape: const StadiumBorder(),
                minimumSize: const Size.fromHeight(54),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 14,
                ),
              ),
              onPressed: () => openObserverEntry(
                context,
                accountEnabled
                    ? const ObserverSignIn(accountEnabled: true)
                    : const ObserverOnboarding(),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      accountEnabled ? 'Sign in' : 'Begin your journey',
                      style: const TextStyle(
                        fontFamily: 'Manrope',
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  const Icon(Icons.arrow_forward, size: 20),
                ],
              ),
            ),
            if (!accountEnabled) ...[
              const SizedBox(height: 3),
              TextButton(
                style: TextButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                onPressed: () => openObserverEntry(
                  context,
                  const ObserverSignIn(accountEnabled: false),
                ),
                child: const Text.rich(
                  TextSpan(
                    text: 'Already an observer? ',
                    style: TextStyle(
                      color: Color(0xffbcbcb9),
                      fontFamily: 'Manrope',
                    ),
                    children: [
                      TextSpan(
                        text: 'Sign in',
                        style: TextStyle(
                          color: Color(0xfff3f0e8),
                          decoration: TextDecoration.underline,
                          decorationColor: Color(0xffa8a7a0),
                        ),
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
