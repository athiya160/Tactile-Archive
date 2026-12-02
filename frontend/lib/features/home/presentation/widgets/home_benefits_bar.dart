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
      'bg': Color(0xFFE8F5E9),
      'iconColor': Color(0xFF2E7D32),
    },
    {
      'icon': FontAwesomeIcons.shieldHalved,
      'label': 'Escrow Protected',
      'bg': Color(0xFFFFF8E1),
      'iconColor': Color(0xFFB7791F),
    },
    {
      'icon': FontAwesomeIcons.locationDot,
      'label': 'Verified Exchange Hubs',
      'bg': Color(0xFFE3F2FD),
      'iconColor': Color(0xFF1565C0),
    },
    {
      'icon': FontAwesomeIcons.rotateLeft,
      'label': 'Flexible Returns',
      'bg': Color(0xFFF3E5F5),
      'iconColor': Color(0xFF7B1FA2),
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DSColors.paperWhite,
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
          decoration: BoxDecoration(
            color: DSColors.warmIvory,
            borderRadius: BorderRadius.circular(16),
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
                        Expanded(child: _buildItem(_benefits[0])),
                        const SizedBox(width: 12),
                        Expanded(child: _buildItem(_benefits[1])),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(child: _buildItem(_benefits[2])),
                        const SizedBox(width: 12),
                        Expanded(child: _buildItem(_benefits[3])),
                      ],
                    ),
                  ],
                );
              }

              return Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: _benefits.map((b) => Expanded(child: _buildItem(b))).toList(),
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _buildItem(Map<String, dynamic> item) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: item['bg'] as Color,
            shape: BoxShape.circle,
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
        Flexible(
          child: Text(
            item['label'] as String,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              color: DSColors.deepForestGreen,
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
