import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';

/// Dedicated Features Showcase Section for The Tactile Archive.
/// Houses Book Renting alongside AI Discovery, Vision Shelf Scanning,
/// Academic Semester Planning, Damage Inspection, and Archive AI Concierge.
class HomeFeaturesSection extends StatelessWidget {
  const HomeFeaturesSection({super.key});

  static final List<_FeatureItem> _features = [
    const _FeatureItem(
      badge: 'BOOK RENTING',
      title: 'Flexible Book Renting',
      description:
          'Rent physical editions and academic textbooks for weekly or semester durations with transparent terms and escrow protection.',
      ctaLabel: 'Browse Rentals →',
      icon: FontAwesomeIcons.calendarCheck,
      accent: DSColors.mutedTerracotta,
      iconBg: Color(0xFFFBE9E7),
      route: '/browse?listingType=forRent',
      useGo: true,
    ),
    const _FeatureItem(
      badge: 'AI RECOMMENDATIONS',
      title: 'AI Mood Match',
      description:
          'Describe your mood, favorite themes, or reading goals to get personalized recommendations from our catalog.',
      ctaLabel: 'Discover Match →',
      icon: FontAwesomeIcons.brain,
      accent: Color(0xFF2E7D32),
      iconBg: Color(0xFFE8F5E9),
      route: '/mood-match',
    ),
    const _FeatureItem(
      badge: 'VISION AI',
      title: 'Smart Shelf Scanner',
      description:
          'Snap a photo of any bookshelf to identify titles and check real-time catalog availability instantly.',
      ctaLabel: 'Scan Shelf →',
      icon: FontAwesomeIcons.camera,
      accent: Color(0xFF1565C0),
      iconBg: Color(0xFFE3F2FD),
      route: '/shelf-scanner',
    ),
    const _FeatureItem(
      badge: 'SAFE EXCHANGE',
      title: 'Verified Exchange Hubs',
      description:
          'Meet local readers at verified partner hubs and lockers for safe peer exchanges and pickups.',
      ctaLabel: 'View Hubs →',
      icon: FontAwesomeIcons.locationDot,
      accent: Color(0xFFB7791F),
      iconBg: Color(0xFFFFF8E1),
      route: '/exchange-map',
    ),
    const _FeatureItem(
      badge: 'CONDITION CHECK',
      title: 'AI Damage Inspector',
      description:
          'Verify physical book condition before and after handoffs with guided archival photo inspection.',
      ctaLabel: 'Inspect Condition →',
      icon: FontAwesomeIcons.magnifyingGlass,
      accent: Color(0xFFC2185B),
      iconBg: Color(0xFFFCE4EC),
      route: '/inspect-damage',
    ),
    const _FeatureItem(
      badge: '24/7 CONCIERGE',
      title: 'Ask Archive AI',
      description:
          'Chat with our literary concierge for book summaries, reading plans, and catalog discovery anytime.',
      ctaLabel: 'Ask Archive AI →',
      icon: FontAwesomeIcons.wandMagicSparkles,
      accent: DSColors.deepForestGreen,
      iconBg: Color(0xFFE6F4EE),
      route: '/archive-ai',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1024;
    final isTablet = screenWidth >= 640 && screenWidth < 1024;

    return Container(
      width: double.infinity,
      color: DSColors.paperWhite,
      padding: EdgeInsets.symmetric(
        vertical: isDesktop ? 52 : 32,
        horizontal: isDesktop ? 32 : 16,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'PLATFORM FEATURES',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.3,
                            color: DSColors.mutedTerracotta,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Everything You Need to Read, Rent & Learn',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isDesktop ? 30 : 22,
                            fontWeight: FontWeight.bold,
                            color: DSColors.deepForestGreen,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Explore flexible book renting alongside AI-powered discovery, study planning, and condition verification.',
                          style: GoogleFonts.inter(
                            fontSize: isDesktop ? 14 : 13,
                            color: DSColors.textLight,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              if (isDesktop)
                Column(
                  children: [
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < 3; i++) ...[
                            Expanded(child: _FeatureTile(item: _features[i])),
                            if (i < 2) const SizedBox(width: 18),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 3; i < 6; i++) ...[
                            Expanded(child: _FeatureTile(item: _features[i])),
                            if (i < 5) const SizedBox(width: 18),
                          ],
                        ],
                      ),
                    ),
                  ],
                )
              else if (isTablet)
                Column(
                  children: [
                    for (var row = 0; row < 3; row++) ...[
                      IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: _FeatureTile(item: _features[row * 2])),
                            const SizedBox(width: 16),
                            Expanded(child: _FeatureTile(item: _features[row * 2 + 1])),
                          ],
                        ),
                      ),
                      if (row < 2) const SizedBox(height: 16),
                    ],
                  ],
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < _features.length; i++) ...[
                      _FeatureTile(item: _features[i]),
                      if (i < _features.length - 1) const SizedBox(height: 12),
                    ],
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureItem {
  final String badge;
  final String title;
  final String description;
  final String ctaLabel;
  final dynamic icon;
  final Color accent;
  final Color iconBg;
  final String route;
  final bool useGo;

  const _FeatureItem({
    required this.badge,
    required this.title,
    required this.description,
    required this.ctaLabel,
    required this.icon,
    required this.accent,
    required this.iconBg,
    required this.route,
    this.useGo = false,
  });
}

class _FeatureTile extends StatefulWidget {
  final _FeatureItem item;
  const _FeatureTile({required this.item});

  @override
  State<_FeatureTile> createState() => _FeatureTileState();
}

class _FeatureTileState extends State<_FeatureTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: () {
          if (item.useGo) {
            context.go(item.route);
          } else {
            context.push(item.route);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          transform: Matrix4.translationValues(0, _hovered ? -3 : 0, 0),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: DSColors.warmIvory,
            borderRadius: BorderRadius.circular(DSRadius.card),
            border: Border.all(
              color: _hovered ? item.accent.withValues(alpha: 0.45) : DSColors.softBorder,
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: _hovered ? 0.06 : 0.02),
                blurRadius: _hovered ? 16 : 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: item.iconBg,
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: FaIcon(
                            item.icon,
                            color: item.accent,
                            size: 18,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: item.accent.withValues(alpha: 0.10),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          item.badge,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.6,
                            color: item.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    item.title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: DSColors.deepForestGreen,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    item.description,
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: DSColors.textLight,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                item.ctaLabel,
                style: GoogleFonts.inter(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: item.accent,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
