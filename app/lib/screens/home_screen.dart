import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../core/app_colors.dart';
import '../core/haptics.dart';
import '../core/play_review.dart';
import '../core/prefs.dart';
import '../core/strings.dart';
import '../game/game_logic.dart';
import '../game/game_screen.dart';
import '../monetization/ad_config.dart';
import '../monetization/ads_manager.dart';
import '../monetization/iap_manager.dart';
import '../widgets/banner_ad_widget.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.language,
    required this.onLanguageChanged,
  });

  final String? language;
  final ValueChanged<String?> onLanguageChanged;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  StreamSubscription<IapMessage>? _iapSub;
  Timer? _reviewTimer;
  bool _reviewInProgress = false;

  @override
  void initState() {
    super.initState();
    _iapSub = IapManager.instance.messages.listen(_onIapMessage);
    // Only on a new session, not when the home route is revealed after a loss.
    if (PlayReview.eligible) {
      _reviewTimer = Timer(const Duration(seconds: 15), _maybeRequestReview);
    }
  }

  Future<void> _maybeRequestReview() async {
    bool isSafe() =>
        mounted &&
        ModalRoute.of(context)?.isCurrent == true &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
    if (!isSafe()) return;
    _reviewInProgress = true;
    try {
      await PlayReview.requestOnce(isSafe: isSafe);
    } finally {
      _reviewInProgress = false;
    }
  }

  void _onIapMessage(IapMessage message) {
    if (!mounted) return;
    final s = S.of(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(switch (message) {
          IapMessage.purchased => s.purchaseThanks,
          IapMessage.failed => s.purchaseFailed,
        }),
      ),
    );
  }

  @override
  void dispose() {
    _reviewTimer?.cancel();
    _iapSub?.cancel();
    super.dispose();
  }

  void _play() {
    if (_reviewInProgress) return;
    _reviewTimer?.cancel();
    hapticTap();
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const GameScreen()));
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.https('leeeo.github.io', '/color-rush/privacy.html');
    try {
      if (await launchUrl(uri, mode: LaunchMode.externalApplication)) return;
    } on PlatformException {
      // A device without an available browser can reject the launch.
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(S.of(context).privacyPolicyOpenFailed)),
    );
  }

  void _showHowToPlay() {
    final s = S.of(context);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(s.howToPlay),
        content: Text(s.howToPlayBody, style: const TextStyle(height: 1.5)),
        actions: [
          TextButton(
            onPressed: _openPrivacyPolicy,
            child: Text(s.privacyPolicy),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(s.ok),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: Listenable.merge([
            AdsManager.instance,
            IapManager.instance,
          ]),
          builder: (context, _) => Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    PopupMenuButton<String>(
                      tooltip: s.language,
                      initialValue: widget.language ?? '',
                      onSelected: (code) =>
                          widget.onLanguageChanged(code.isEmpty ? null : code),
                      icon: Icon(
                        Icons.language,
                        color: colors.onSurfaceVariant,
                      ),
                      itemBuilder: (context) => [
                        PopupMenuItem(value: '', child: Text(s.systemLanguage)),
                        const PopupMenuItem(value: 'ko', child: Text('한국어')),
                        const PopupMenuItem(
                          value: 'en',
                          child: Text('English'),
                        ),
                        const PopupMenuItem(value: 'ja', child: Text('日本語')),
                      ],
                    ),
                    // GDPR: EEA 사용자에게는 동의 재설정 진입점 노출이 필수
                    if (AdsManager.instance.privacyOptionsRequired)
                      IconButton(
                        tooltip: s.privacySettings,
                        onPressed: AdsManager.instance.showPrivacyOptionsForm,
                        icon: Icon(
                          Icons.privacy_tip_outlined,
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    IconButton(
                      tooltip: s.haptics,
                      onPressed: () =>
                          setState(() => Prefs.hapticsOn = !Prefs.hapticsOn),
                      icon: Icon(
                        Prefs.hapticsOn
                            ? Icons.vibration
                            : Icons.smartphone_outlined,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                    IconButton(
                      tooltip: s.howToPlay,
                      onPressed: _showHowToPlay,
                      icon: Icon(
                        Icons.help_outline,
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              const _Wordmark(),
              const SizedBox(height: 12),
              Text(
                s.tagline,
                textAlign: TextAlign.center,
                style: TextStyle(color: colors.onSurfaceVariant, fontSize: 14),
              ),
              const SizedBox(height: 40),
              _BestScoreChip(label: s.best, score: Prefs.highScore),
              const SizedBox(height: 28),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 48),
                child: SizedBox(
                  width: double.infinity,
                  height: 64,
                  child: FilledButton(
                    onPressed: _play,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primary,
                      foregroundColor: colors.onPrimary,
                      textStyle: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: Text(s.play),
                  ),
                ),
              ),
              if (AdConfig.adsEnabled) ...[
                const SizedBox(height: 20),
                _PurchaseRow(s: s),
              ],
              const Spacer(),
              if (AdConfig.adsEnabled) const BannerAdWidget(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    final letters = S.of(context).appTitle.toUpperCase();
    final brightness = Theme.of(context).brightness;
    const palette = [
      GameColor.red,
      GameColor.orange,
      GameColor.yellow,
      GameColor.green,
      GameColor.blue,
      GameColor.purple,
    ];
    var colorIndex = 0;
    return Text.rich(
      TextSpan(
        children: [
          for (final ch in letters.split(''))
            TextSpan(
              text: ch,
              style: TextStyle(
                color: ch == ' '
                    ? null
                    : AppColors.of(
                        palette[colorIndex++ % palette.length],
                        brightness,
                      ),
              ),
            ),
        ],
      ),
      style: const TextStyle(
        fontSize: 44,
        fontWeight: FontWeight.w900,
        letterSpacing: 2,
        height: 1,
      ),
      textAlign: TextAlign.center,
    );
  }
}

class _BestScoreChip extends StatelessWidget {
  const _BestScoreChip({required this.label, required this.score});

  final String label;
  final int score;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_events, color: colors.tertiary, size: 20),
          const SizedBox(width: 8),
          Text(
            '$label  $score',
            style: TextStyle(
              color: colors.onSurface,
              fontWeight: FontWeight.w700,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}

class _PurchaseRow extends StatelessWidget {
  const _PurchaseRow({required this.s});

  final S s;

  @override
  Widget build(BuildContext context) {
    final iap = IapManager.instance;
    final colors = Theme.of(context).colorScheme;
    if (Prefs.adsRemoved) {
      return Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.check_circle, color: colors.primary, size: 16),
          const SizedBox(width: 6),
          Text(
            s.adsRemoved,
            style: TextStyle(color: colors.onSurfaceVariant, fontSize: 13),
          ),
        ],
      );
    }
    if (!iap.canBuy) return const SizedBox(height: 20);
    final price = iap.priceLabel;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        TextButton.icon(
          onPressed: iap.purchasePending ? null : iap.buyRemoveAds,
          icon: const Icon(Icons.block, size: 16),
          label: Text(
            price == null ? s.removeAds : '${s.removeAds} · $price',
            style: const TextStyle(fontSize: 13),
          ),
          style: TextButton.styleFrom(foregroundColor: colors.onSurfaceVariant),
        ),
        const SizedBox(width: 4),
        TextButton(
          onPressed: iap.restorePurchases,
          style: TextButton.styleFrom(foregroundColor: colors.onSurfaceVariant),
          child: Text(s.restorePurchase, style: const TextStyle(fontSize: 13)),
        ),
      ],
    );
  }
}
