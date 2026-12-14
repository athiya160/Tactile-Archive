import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';

class HomeStepsSection extends StatelessWidget {
  const HomeStepsSection({super.key});

  static const _steps = [
    {
      'step': 1,
      'icon': FontAwesomeIcons.compass,
      'title': '1. Discover',
      'desc': 'Search verified books across academic and general shelves.',
    },
    {
      'step': 2,
      'icon': FontAwesomeIcons.comments,
      'title': '2. Connect',
      'desc': 'Message local providers or select your transaction mode.',
    },
    {
      'step': 3,
      'icon': FontAwesomeIcons.rightLeft,
      'title': '3. Exchange',
      'desc': 'Complete escrow-protected purchase, rental, or borrow handoff.',
    },
    {
      'step': 4,
      'icon': FontAwesomeIcons.bookOpen,
      'title': '4. Read & Return',
      'desc': 'Enjoy your physical edition, return on time, or relist later.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isDesktop ? 44 : 26,
        horizontal: isDesktop ? 32 : 16,
      ),
      color: DSColors.paperWhite,
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Column(
            crossAxisAlignment: isDesktop
                ? CrossAxisAlignment.center
                : CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: isDesktop
                    ? MainAxisAlignment.center
                    : MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: isDesktop
                          ? CrossAxisAlignment.center
                          : CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.timeline_rounded,
                              color: DSColors.mutedTerracotta,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                'SIMPLE 4-STEP PROCESS',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.inter(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.2,
                                  color: DSColors.mutedTerracotta,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'How It Works',
                          style: GoogleFonts.playfairDisplay(
                            fontSize: isDesktop ? 28 : 22,
                            fontWeight: FontWeight.bold,
                            color: DSColors.deepForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Four clear steps from discovery to delivery across our community book network.',
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: DSColors.textLight,
                ),
                textAlign: isDesktop ? TextAlign.center : TextAlign.start,
              ),
              const SizedBox(height: 22),
              if (isDesktop)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (int i = 0; i < _steps.length; i++) ...[
                        Expanded(
                          child: _buildDesktopStepCard(_steps[i], i + 1),
                        ),
                        if (i < _steps.length - 1)
                          const Padding(
                            padding: EdgeInsets.symmetric(horizontal: 6),
                            child: Center(
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: DSColors.antiqueGold,
                                size: 20,
                              ),
                            ),
                          ),
                      ],
                    ],
                  ),
                )
              else
                SizedBox(
                  height: 148,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: _steps.length,
                    separatorBuilder: (context, index) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      return _buildMobileStepCard(_steps[index], index + 1);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileStepCard(Map<String, dynamic> item, int stepNumber) {
    return Container(
      width: 224,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: DSColors.warmIvory,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DSColors.softBorder, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: DSColors.deepForestGreen,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  'STEP 0$stepNumber',
                  style: GoogleFonts.inter(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: DSColors.softMint,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: DSColors.deepForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                child: Center(
                  child: FaIcon(
                    item['icon'] as dynamic,
                    color: DSColors.deepForestGreen,
                    size: 13,
                  ),
                ),
              ),
            ],
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['title'] as String,
                style: GoogleFonts.playfairDisplay(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: DSColors.charcoal,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                item['desc'] as String,
                style: GoogleFonts.inter(
                  fontSize: 11.5,
                  color: DSColors.textLight,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDesktopStepCard(Map<String, dynamic> item, int stepNumber) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: DSColors.warmIvory,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DSColors.softBorder),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: DSColors.deepForestGreen,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '0$stepNumber',
                  style: GoogleFonts.inter(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: DSColors.paperWhite,
                  ),
                ),
              ),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: DSColors.softMint,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: DSColors.deepForestGreen.withValues(alpha: 0.2),
                  ),
                ),
                child: Center(
                  child: FaIcon(
                    item['icon'] as dynamic,
                    color: DSColors.deepForestGreen,
                    size: 16,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              item['title'] as String,
              style: GoogleFonts.playfairDisplay(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: DSColors.charcoal,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              item['desc'] as String,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: DSColors.textLight,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
