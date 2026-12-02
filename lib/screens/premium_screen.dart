import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../monetization/monetization.dart';
import '../theme.dart';
import '../widgets/common.dart';

/// "Zonder advertenties" — the one-time purchase that removes the ad shown
/// after every game, plus restore and privacy settings.
class PremiumScreen extends StatelessWidget {
  const PremiumScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final m = context.watch<Monetization>();
    return Scaffold(
      body: MwBackground(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            MwHeader(
              title: 'Zonder advertenties',
              fontSize: 24,
              onBack: () => Navigator.of(context).pop(),
              actions: const [ThemeToggleCircle()],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                children: [
                  if (m.adsRemoved) ...[
                    const SizedBox(height: 24),
                    Container(
                      width: 64,
                      height: 64,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.primary.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.check_rounded,
                          size: 34, color: p.primary),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Je speelt zonder advertenties',
                      textAlign: TextAlign.center,
                      style: MwText.t(22, weight: MwText.black),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Bedankt voor je steun! Veel plezier met Meneer Wit.',
                      textAlign: TextAlign.center,
                      style: MwText.t(14, color: p.mutedForeground),
                    ),
                  ] else ...[
                    Text(
                      'Meneer Wit blijft gratis te spelen. Na elk spel zie je '
                      'een korte advertentie; daarmee houden we het spel in de '
                      'lucht. Wil je die niet meer zien? Met één eenmalige '
                      'aankoop speel je voor altijd zonder advertenties.',
                      style: MwText.t(15, color: p.mutedForeground),
                    ),
                    const SizedBox(height: 24),
                    for (final t in const [
                      'Geen advertenties meer na een spel',
                      'Eenmalige betaling, geen abonnement',
                      'Geldt ook na opnieuw installeren',
                      'Je steunt nieuwe woorden en updates',
                    ])
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Row(
                          children: [
                            Icon(Icons.check_rounded,
                                size: 18, color: p.primary),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(t,
                                  style: MwText.t(14,
                                      weight: MwText.semibold)),
                            ),
                          ],
                        ),
                      ),
                  ],
                  if (m.message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      m.message!,
                      textAlign: TextAlign.center,
                      style: MwText.t(14,
                          weight: MwText.semibold, color: p.destructive),
                    ),
                  ],
                ],
              ),
            ),
            if (!m.adsRemoved) ...[
              MwButton(
                label: m.busy
                    ? 'Even geduld...'
                    : m.canPurchase
                        ? 'Koop voor ${m.price}'
                        : 'Niet beschikbaar',
                icon: m.canPurchase && !m.busy ? Icons.chevron_right : null,
                onTap: m.canPurchase && !m.busy ? m.buyRemoveAds : null,
              ),
              const SizedBox(height: 12),
              MwButton(
                label: 'Aankoop herstellen',
                variant: MwButtonVariant.secondary,
                height: 48,
                fontSize: 16,
                onTap: m.busy ? null : m.restorePurchases,
              ),
            ] else
              MwButton(
                label: 'Speel nu',
                onTap: () => Navigator.of(context).pop(),
              ),
            if (m.privacyOptionsRequired) ...[
              const SizedBox(height: 8),
              TextButton(
                onPressed: m.showPrivacyOptions,
                child: Text(
                  'Privacy-instellingen advertenties',
                  style: MwText.t(13,
                      weight: MwText.semibold, color: p.mutedForeground),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Pop-up offered after an ad: one-time purchase to remove all ads.
Future<void> showRemoveAdsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final p = ctx.palette;
      final m = ctx.watch<Monetization>();
      if (m.adsRemoved) {
        // Purchase completed while the dialog was open.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (ctx.mounted && Navigator.of(ctx).canPop()) {
            Navigator.of(ctx).pop();
          }
        });
      }
      return Dialog(
        backgroundColor: p.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(MwRadius.x3),
          side: BorderSide(color: p.border),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.primary.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: Icon(Icons.block_rounded, size: 32, color: p.primary),
              ),
              const SizedBox(height: 16),
              Text(
                'Genoeg van advertenties?',
                textAlign: TextAlign.center,
                style: MwText.t(22, weight: MwText.black),
              ),
              const SizedBox(height: 8),
              Text(
                'Voor maar ${m.price} - eenmalig - verdwijnen alle '
                'advertenties voor altijd. Geen abonnement.',
                textAlign: TextAlign.center,
                style: MwText.t(15, color: p.mutedForeground),
              ),
              if (m.message != null) ...[
                const SizedBox(height: 12),
                Text(
                  m.message!,
                  textAlign: TextAlign.center,
                  style: MwText.t(13,
                      weight: MwText.semibold, color: p.destructive),
                ),
              ],
              const SizedBox(height: 20),
              MwButton(
                label: m.busy ? 'Even geduld...' : 'Verwijder advertenties',
                height: 52,
                fontSize: 16,
                onTap: m.busy ? null : m.buyRemoveAds,
              ),
              const SizedBox(height: 4),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: Text(
                  'Misschien later',
                  style: MwText.t(14,
                      weight: MwText.semibold, color: p.mutedForeground),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}
