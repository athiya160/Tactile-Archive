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
    final isNarrow = MediaQuery.of(context).size.width < 640;

    return Container(
      width: double.infinity,
      color: DSColors.warmIvory,
      padding: EdgeInsets.symmetric(
        vertical: 24,
        horizontal: isNarrow ? 16 : 24,
      ),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Container(
          padding: EdgeInsets.all(isNarrow ? 20 : 28),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFFFE0B2)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Share or Sell Books With the Archive',
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isNarrow ? 20 : 24,
                        fontWeight: FontWeight.bold,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'List physical books you no longer need through the Provider Hub and manage handoffs securely.',
                      style: GoogleFonts.inter(
                        fontSize: 13.5,
                        color: DSColors.textLight,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => _handleProviderAction(context),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DSColors.deepForestGreen,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                        ),
                        elevation: 0,
                      ),
                      icon: const FaIcon(FontAwesomeIcons.store, size: 12),
                      label: Text(
                        ApiService.isLoggedIn && ApiService.isProvider
                            ? 'Manage Store →'
                            : 'Become a Provider →',
                        style: GoogleFonts.inter(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isNarrow) ...[
                const SizedBox(width: 24),
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: DSColors.mutedTerracotta.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.menu_book_rounded,
                    size: 42,
                    color: DSColors.mutedTerracotta,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
