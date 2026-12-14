import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';

/// Shared editorial bookstore showcase panel used across both Login and
/// Sign Up screens, uniting warm-cream editorial scrims over `assets/images/hero.png`
/// with forest-green typography and antique-gold accents.
class AuthEditorialPanel extends StatelessWidget {
  final BorderRadius borderRadius;
  final bool fullHeight;
  final EdgeInsetsGeometry padding;

  const AuthEditorialPanel({
    super.key,
    this.borderRadius = BorderRadius.zero,
    this.fullHeight = false,
    this.padding = const EdgeInsets.all(32),
  });

  @override
  Widget build(BuildContext context) {
    final content = Padding(
      padding: padding,
      child: Column(
        mainAxisSize: fullHeight ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              // Circular forest-green & gold emblem + editorial eyebrow
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: DSColors.deepForestGreen,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: DSColors.antiqueGold,
                        width: 1.4,
                      ),
                    ),
                    child: const Icon(
                      Icons.auto_stories_rounded,
                      size: 18,
                      color: DSColors.antiqueGold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'THE TACTILE ARCHIVE',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                            color: DSColors.deepForestGreen,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'DISCOVER · READ · GROW',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.4,
                            color: DSColors.mutedTerracotta,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              SizedBox(height: fullHeight ? 24 : 18),

              Text.rich(
                TextSpan(
                  style: GoogleFonts.playfairDisplay(
                    fontSize: fullHeight ? 36 : 26,
                    fontWeight: FontWeight.w800,
                    color: DSColors.deepForestGreen,
                    height: 1.12,
                    letterSpacing: -0.4,
                  ),
                  children: const [
                    TextSpan(text: 'One world.\n'),
                    TextSpan(
                      text: 'Three ways',
                      style: TextStyle(color: Color(0xFFC59B43)),
                    ),
                    TextSpan(text: ' to read.'),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'A serene marketplace uniting general reading, semester textbooks, and independent local book lenders.',
                style: GoogleFonts.inter(
                  fontSize: fullHeight ? 14 : 12.5,
                  color: DSColors.charcoal.withValues(alpha: 0.8),
                  height: 1.5,
                ),
              ),
              SizedBox(height: fullHeight ? 24 : 18),

              const _EditorialFeatureTile(
                icon: Icons.shopping_bag_outlined,
                title: 'Customer & Reading Marketplace',
                subtitle:
                    'Buy, rent, or borrow physical books and curate your personal bookshelf.',
              ),
              const SizedBox(height: 10),
              const _EditorialFeatureTile(
                icon: Icons.school_outlined,
                title: 'Student Academic Hub',
                subtitle:
                    'Match semester textbooks, plan study goals, and borrow peer editions.',
              ),
              const SizedBox(height: 10),
              const _EditorialFeatureTile(
                icon: Icons.storefront_outlined,
                title: 'Provider Storefront',
                subtitle:
                    'List physical books for sale, rent, or lending with escrow protection.',
              ),
            ],
          ),
          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              color: DSColors.deepForestGreen,
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: DSColors.deepForestGreen.withValues(alpha: 0.2),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.lock_outline_rounded,
                  size: 15,
                  color: DSColors.antiqueGold,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '256-Bit SSL Encrypted • Community Escrow Protection',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: DSColors.paperWhite,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    return ClipRRect(
      borderRadius: borderRadius,
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF6EFE2),
          border: Border.all(color: DSColors.softBorder.withValues(alpha: 0.7)),
          borderRadius: borderRadius,
        ),
        child: Stack(
          fit: fullHeight ? StackFit.expand : StackFit.loose,
          children: [
            Positioned.fill(
              child: Image.asset(
                'assets/images/hero.png',
                fit: BoxFit.cover,
                alignment: const Alignment(0.25, 0.15),
                errorBuilder: (context, error, stackTrace) =>
                    const SizedBox.shrink(),
              ),
            ),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.0, 0.52, 1.0],
                    colors: [
                      Color(0xF5FAF6EE),
                      Color(0xE8F6EFE2),
                      Color(0xD8EDE3D0),
                    ],
                  ),
                ),
              ),
            ),
            if (fullHeight)
              Center(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: content,
                  ),
                ),
              )
            else
              content,
          ],
        ),
      ),
    );
  }
}

class _EditorialFeatureTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _EditorialFeatureTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: DSColors.paperWhite.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DSColors.softBorder),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: DSColors.deepForestGreen.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 17, color: DSColors.deepForestGreen),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: DSColors.charcoal.withValues(alpha: 0.72),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
