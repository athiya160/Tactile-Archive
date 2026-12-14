import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';

class HomeWhyChooseUsSection extends StatelessWidget {
  const HomeWhyChooseUsSection({super.key});

  static const _features = [
    {
      'icon': FontAwesomeIcons.users,
      'title': 'Community Driven',
      'desc': 'Built by readers, for readers across neighborhoods & campuses',
    },
    {
      'icon': FontAwesomeIcons.shieldHalved,
      'title': 'Safe & Secure',
      'desc': 'Verified accounts, escrow holds & safe pickup handoffs',
    },
    {
      'icon': FontAwesomeIcons.tag,
      'title': 'Affordable Access',
      'desc': 'Fair pricing across buying, renting & free lending',
    },
    {
      'icon': FontAwesomeIcons.leaf,
      'title': 'Sustainable',
      'desc': 'Giving physical print books a second life across readers',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isDesktop ? 42 : 24,
        horizontal: isDesktop ? 32 : 16,
      ),
      color: DSColors.warmIvory,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: isDesktop
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: DSColors.deepForestGreen,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'TACTILE ASSURED',
                    style: GoogleFonts.inter(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.2,
                      color: DSColors.deepForestGreen,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Why Choose The Tactile Archive?',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isDesktop ? 28 : 22,
                  fontWeight: FontWeight.bold,
                  color: DSColors.deepForestGreen,
                ),
              ),
              const SizedBox(height: 20),
              if (isDesktop)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < _features.length; i++) ...[
                        Expanded(child: _buildDesktopFeatureItem(_features[i])),
                        if (i < _features.length - 1) const SizedBox(width: 16),
                      ],
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _buildMobileTrustCard(_features[0])),
                        const SizedBox(width: 10),
                        Expanded(child: _buildMobileTrustCard(_features[1])),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _buildMobileTrustCard(_features[2])),
                        const SizedBox(width: 10),
                        Expanded(child: _buildMobileTrustCard(_features[3])),
                      ],
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileTrustCard(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: DSColors.paperWhite,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: DSColors.softBorder, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: DSColors.softMint,
              shape: BoxShape.circle,
              border: Border.all(
                color: DSColors.deepForestGreen.withValues(alpha: 0.16),
              ),
            ),
            child: Center(
              child: FaIcon(
                item['icon'] as dynamic,
                color: DSColors.deepForestGreen,
                size: 14,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  item['title'] as String,
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item['desc'] as String,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    color: DSColors.textLight,
                    height: 1.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopFeatureItem(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: DSColors.paperWhite,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DSColors.softBorder),
      ),
      child: Column(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: DSColors.softMint,
              shape: BoxShape.circle,
              border: Border.all(
                color: DSColors.deepForestGreen.withValues(alpha: 0.16),
              ),
            ),
            child: Center(
              child: FaIcon(
                item['icon'] as dynamic,
                color: DSColors.deepForestGreen,
                size: 18,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item['title'] as String,
            style: GoogleFonts.playfairDisplay(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: DSColors.charcoal,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 5),
          Text(
            item['desc'] as String,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: DSColors.textLight,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
