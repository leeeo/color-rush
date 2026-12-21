import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:leeeo_app_core/leeeo_app_core.dart';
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
    this.themeController,
    this.version,
  });

  final String? language;
  final ValueChanged<String?> onLanguageChanged;
  final ThemeModeController? themeController;
  final Future<String?>? version;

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
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => Theme(
          data: AppColors.theme(Theme.of(context).brightness),
          child: const GameScreen(),
        ),
      ),
    );
  }

  void _openSettings() {
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (context) => FutureBuilder<String?>(
          future: widget.version,
          builder: (context, version) => ListenableBuilder(
            listenable: AdsManager.instance,
            builder: (context, _) => _Settings(
              language: widget.language,
              onLanguageChanged: widget.onLanguageChanged,
              themeController: widget.themeController,
              version: version.data,
              showHelp: () => _showHowToPlay(context),
            ),
          ),
        ),
      ),
    );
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

  void _showHowToPlay(BuildContext context) {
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
          builder: (context, _) => CustomScrollView(
            slivers: [
              SliverFillRemaining(
                hasScrollBody: false,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeeeoSpace.sm,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            tooltip: s.howToPlay,
                            onPressed: () => _showHowToPlay(context),
                            icon: Icon(
                              Icons.help_outline,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          IconButton(
                            tooltip: LeeeoSettingsStrings.forLocale(
                              Localizations.localeOf(context),
                            ).title,
                            onPressed: _openSettings,
                            icon: Icon(
                              Icons.settings_outlined,
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    const _Wordmark(),
                    const SizedBox(height: LeeeoSpace.md),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeeeoSpace.lg,
                      ),
                      child: Text(
                        s.tagline,
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ),
                    const SizedBox(height: LeeeoSpace.xxl + LeeeoSpace.sm),
                    _BestScoreChip(label: s.best, score: Prefs.highScore),
                    const SizedBox(height: LeeeoSpace.xl + LeeeoSpace.xs),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: LeeeoSpace.xl,
                      ),
                      child: SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _play,
                          style: FilledButton.styleFrom(
                            backgroundColor: colors.primary,
                            foregroundColor: colors.onPrimary,
                            minimumSize: const Size(
                              LeeeoSpace.touch,
                              LeeeoSpace.touch + LeeeoSpace.lg,
                            ),
                            padding: const EdgeInsets.all(LeeeoSpace.lg),
                            textStyle: const TextStyle(
                              fontSize: LeeeoType.headingSmall,
                              fontWeight: FontWeight.w800,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                LeeeoRadius.medium,
                              ),
                            ),
                          ),
                          child: Text(s.play, textAlign: TextAlign.center),
                        ),
                      ),
                    ),
                    if (AdConfig.adsEnabled) ...[
                      const SizedBox(height: LeeeoSpace.lg + LeeeoSpace.xs),
                      _PurchaseRow(s: s),
                    ],
                    const Spacer(),
                    if (AdConfig.adsEnabled) const BannerAdWidget(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Settings extends StatefulWidget {
  const _Settings({
    required this.language,
    required this.onLanguageChanged,
    required this.themeController,
    required this.version,
    required this.showHelp,
  });

  final String? language;
  final ValueChanged<String?> onLanguageChanged;
  final ThemeModeController? themeController;
  final String? version;
  final VoidCallback showHelp;

  @override
  State<_Settings> createState() => _SettingsState();
}

class _SettingsState extends State<_Settings> {
  late String _language = widget.language ?? '';

  @override
  Widget build(BuildContext context) {
    final s = S.of(context);
    return LeeeoSettingsScreen(
      config: LeeeoAppConfig(
        appName: s.appTitle,
        version: widget.version,
        privacyPolicyUrl: Uri.https(
          'leeeo.github.io',
          '/color-rush/privacy.html',
        ),
      ),
      themeController: widget.themeController,
      leading: [
        PopupMenuButton<String>(
          tooltip: s.language,
          initialValue: _language,
          onSelected: (code) {
            setState(() => _language = code);
            widget.onLanguageChanged(code.isEmpty ? null : code);
          },
          itemBuilder: (_) => [
            PopupMenuItem(value: '', child: Text(s.systemLanguage)),
            const PopupMenuItem(value: 'ko', child: Text('한국어')),
            const PopupMenuItem(value: 'en', child: Text('English')),
            const PopupMenuItem(value: 'ja', child: Text('日本語')),
          ],
          child: ListTile(
            leading: const Icon(Icons.language),
            title: Text(s.language),
            subtitle: Text(switch (_language) {
              'ko' => '한국어',
              'en' => 'English',
              'ja' => '日本語',
              _ => s.systemLanguage,
            }),
            trailing: const Icon(Icons.expand_more),
          ),
        ),
        SwitchListTile(
          secondary: const Icon(Icons.vibration),
          title: Text(s.haptics),
          value: Prefs.hapticsOn,
          onChanged: (value) => setState(() => Prefs.hapticsOn = value),
        ),
        ListTile(
          leading: const Icon(Icons.help_outline),
          title: Text(s.howToPlay),
          onTap: widget.showHelp,
        ),
        if (AdsManager.instance.privacyOptionsRequired)
          ListTile(
            leading: const Icon(Icons.privacy_tip_outlined),
            title: Text(s.privacySettings),
            onTap: AdsManager.instance.showPrivacyOptionsForm,
          ),
      ],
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
      padding: const EdgeInsets.symmetric(
        horizontal: LeeeoSpace.lg + LeeeoSpace.xs,
        vertical: LeeeoSpace.sm,
      ),
      decoration: ShapeDecoration(
        color: colors.surface,
        shape: LeeeoRadius.pill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.emoji_events,
            color: colors.tertiary,
            size: LeeeoType.headingSmall,
          ),
          const SizedBox(width: LeeeoSpace.sm),
          Flexible(
            child: Text(
              '$label  $score',
              style: TextStyle(
                color: colors.onSurface,
                fontWeight: FontWeight.w700,
                fontSize: LeeeoType.body,
              ),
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
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: LeeeoSpace.sm,
        children: [
          Icon(Icons.check_circle, color: colors.primary, size: LeeeoType.body),
          Text(
            s.adsRemoved,
            style: TextStyle(
              color: colors.onSurfaceVariant,
              fontSize: LeeeoType.small,
            ),
          ),
        ],
      );
    }
    if (!iap.canBuy) {
      return const SizedBox(height: LeeeoSpace.lg + LeeeoSpace.xs);
    }
    final price = iap.priceLabel;
    return Wrap(
      alignment: WrapAlignment.center,
      spacing: LeeeoSpace.xs,
      children: [
        TextButton.icon(
          onPressed: iap.purchasePending ? null : iap.buyRemoveAds,
          icon: const Icon(Icons.block, size: LeeeoType.body),
          label: Text(
            price == null ? s.removeAds : '${s.removeAds} · $price',
            style: const TextStyle(fontSize: LeeeoType.small),
          ),
          style: TextButton.styleFrom(foregroundColor: colors.onSurfaceVariant),
        ),
        TextButton(
          onPressed: iap.restorePurchases,
          style: TextButton.styleFrom(foregroundColor: colors.onSurfaceVariant),
          child: Text(
            s.restorePurchase,
            style: const TextStyle(fontSize: LeeeoType.small),
          ),
        ),
      ],
    );
  }
}
