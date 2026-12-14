import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';

class HomeBenefitsBar extends StatelessWidget {
  const HomeBenefitsBar({super.key});

  static const _benefits = [
    {
      'icon': FontAwesomeIcons.bookOpen,
      'label': 'Curated Print Catalog',
      'sub': 'Verified print editions',
      'bg': DSColors.softMint,
      'iconColor': DSColors.deepForestGreen,
    },
    {
      'icon': FontAwesomeIcons.shieldHalved,
      'label': 'Escrow Protected',
      'sub': 'Safe buyer & lender payout',
      'bg': DSColors.warmGoldLight,
      'iconColor': Color(0xFF925E0C),
    },
    {
      'icon': FontAwesomeIcons.locationDot,
      'label': 'Verified Exchange Hubs',
      'sub': 'Neighborhood pickup points',
      'bg': Color(0xFFE6F0FA),
      'iconColor': Color(0xFF1E5F9A),
    },
    {
      'icon': FontAwesomeIcons.rotateLeft,
      'label': 'Flexible Returns',
      'sub': 'Weekly or semester terms',
      'bg': Color(0xFFFBE9E7),
      'iconColor': DSColors.mutedTerracotta,
    },
  ];

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 640;

    return Container(
      color: DSColors.paperWhite,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 16 : 22,
        horizontal: isMobile ? 16 : 24,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          padding: EdgeInsets.symmetric(
            horizontal: isMobile ? 14 : 20,
            vertical: isMobile ? 14 : 16,
          ),
          decoration: BoxDecoration(
            color: DSColors.warmIvory,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: DSColors.softBorder),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final isDesktop = constraints.maxWidth >= 768;

              if (!isDesktop) {
                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(child: _BenefitTile(item: _benefits[0])),
                        const SizedBox(width: 10),
                        Expanded(child: _BenefitTile(item: _benefits[1])),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(child: _BenefitTile(item: _benefits[2])),
                        const SizedBox(width: 10),
                        Expanded(child: _BenefitTile(item: _benefits[3])),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var i = 0; i < _benefits.length; i++) ...[
                    Expanded(child: _BenefitTile(item: _benefits[i])),
                    if (i < _benefits.length - 1)
                      Container(
                        width: 1,
                        height: 36,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: DSColors.softBorder,
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BenefitTile extends StatelessWidget {
  final Map<String, dynamic> item;

  const _BenefitTile({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: item['bg'] as Color,
            shape: BoxShape.circle,
            border: Border.all(
              color: (item['iconColor'] as Color).withValues(alpha: 0.16),
            ),
          ),
          child: Center(
            child: FaIcon(
              item['icon'] as dynamic,
              color: item['iconColor'] as Color,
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
                item['label'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: DSColors.deepForestGreen,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 1),
              Text(
                item['sub'] as String,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  color: DSColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
