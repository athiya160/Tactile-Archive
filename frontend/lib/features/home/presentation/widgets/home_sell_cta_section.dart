import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';

class HomeSellCtaSection extends StatelessWidget {
  const HomeSellCtaSection({super.key});

  void _handleProviderAction(BuildContext context) {
    if (!ApiService.isLoggedIn) {
      context.push('/register', extra: UserRole.provider);
    } else if (ApiService.isProvider) {
      context.go('/provider');
    } else {
      context.go('/profile');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isNarrow = MediaQuery.of(context).size.width < 680;
    final isApprovedProvider = ApiService.isLoggedIn && ApiService.isProvider;

    return Container(
      width: double.infinity,
      color: DSColors.warmIvory,
      padding: EdgeInsets.symmetric(
        vertical: 28,
        horizontal: isNarrow ? 16 : 32,
      ),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Container(
          padding: EdgeInsets.all(isNarrow ? 20 : 32),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFFFFBF2), DSColors.warmGoldLight],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(
              color: DSColors.antiqueGold.withValues(alpha: 0.45),
              width: 1.2,
            ),
            boxShadow: [
              BoxShadow(
                color: DSColors.charcoal.withValues(alpha: 0.04),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: DSColors.paperWhite,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: DSColors.antiqueGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        'PROVIDER MARKETPLACE',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.1,
                          color: const Color(0xFF925E0C),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Share or Sell Books With the Archive',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isNarrow ? 21 : 26,
                        fontWeight: FontWeight.bold,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'List physical books for sale, rental, or lending from one approved provider store — with escrow payouts, verification, and exchange hub handoffs.',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: DSColors.textLight,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: () => _handleProviderAction(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DSColors.deepForestGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 22,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const FaIcon(FontAwesomeIcons.store, size: 13),
                      label: Text(
                        isApprovedProvider
                            ? 'Manage Store →'
                            : 'Become a Provider →',
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isNarrow) ...[
                const SizedBox(width: 28),
                SizedBox(
                  width: 170,
                  height: 120,
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.centerRight,
                    children: [
                      Positioned(
                        right: 48,
                        top: 10,
                        child: Transform.rotate(
                          angle: -0.09,
                          child: _miniBookCover(
                            'assets/books/calculus_and_craft.jpg',
                          ),
                        ),
                      ),
                      Positioned(
                        right: 22,
                        top: 4,
                        child: Transform.rotate(
                          angle: -0.02,
                          child: _miniBookCover(
                            'assets/books/crimson_leaves.jpg',
                          ),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        top: 12,
                        child: Transform.rotate(
                          angle: 0.06,
                          child: _miniBookCover(
                            'assets/books/the_goldfinch.jpg',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniBookCover(String asset) {
    return Container(
      width: 68,
      height: 100,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DSColors.paperWhite,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: DSColors.paperWhite, width: 2),
        boxShadow: [
          BoxShadow(
            color: DSColors.charcoal.withValues(alpha: 0.16),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Image.asset(
        asset,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Container(
          color: DSColors.softMint,
          child: const Icon(
            Icons.menu_book_rounded,
            color: DSColors.deepForestGreen,
          ),
        ),
      ),
    );
  }
}
