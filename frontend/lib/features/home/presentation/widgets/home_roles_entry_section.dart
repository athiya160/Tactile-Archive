import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';

/// Presents all LibriFlow user roles and their dedicated authentication /
/// onboarding entry points directly on the public landing page.
class HomeRolesEntrySection extends StatelessWidget {
  const HomeRolesEntrySection({super.key});

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 1080;
    final isTablet = screenWidth >= 640 && screenWidth < 1080;

    return ValueListenableBuilder<bool>(
      valueListenable: ApiService.authState,
      builder: (context, isLoggedIn, _) {
        final cards = [
          _RoleCardData(
            badge: 'MARKETPLACE',
            title: 'Customer',
            description:
                'Discover verified new and pre-owned titles, manage orders, and shop with community escrow safety.',
            icon: Icons.shopping_bag_outlined,
            accent: DSColors.deepForestGreen,
            primaryLabel: isLoggedIn ? 'Open Marketplace' : 'Get Started',
            onPrimaryTap: () => isLoggedIn
                ? context.go('/customer')
                : context.push('/register', extra: UserType.customer),
            secondaryLabel: isLoggedIn ? null : 'Sign In',
            onSecondaryTap: isLoggedIn
                ? null
                : () => context.push('/login', extra: UserRole.customer),
          ),
          _RoleCardData(
            badge: 'STUDY MODE',
            title: 'Student',
            description:
                'Access semester textbook matching, organize academic subjects, and plan exams with AI study tools.',
            icon: Icons.school_outlined,
            accent: const Color(0xFF2E7D32),
            primaryLabel: isLoggedIn && ApiService.activeExperience == UserType.student
                ? 'Student Dashboard'
                : 'Student Sign Up',
            onPrimaryTap: () {
              if (isLoggedIn && ApiService.activeExperience == UserType.student) {
                context.go('/student');
              } else {
                context.push('/register', extra: UserType.student);
              }
            },
            secondaryLabel: isLoggedIn ? null : 'Sign In',
            onSecondaryTap: isLoggedIn ? null : () => context.push('/login'),
          ),
          _RoleCardData(
            badge: 'READING MODE',
            title: 'Reader',
            description:
                'Build your living bookshelf, track annual reading goals, and explore curated reading companion insights.',
            icon: Icons.auto_stories_outlined,
            accent: const Color(0xFF2B6CB0),
            primaryLabel: isLoggedIn && ApiService.activeExperience == UserType.reader
                ? 'Reading Home'
                : 'Reader Sign Up',
            onPrimaryTap: () {
              if (isLoggedIn && ApiService.activeExperience == UserType.reader) {
                context.go('/reader');
              } else {
                context.push('/register', extra: UserType.reader);
              }
            },
            secondaryLabel: isLoggedIn ? null : 'Sign In',
            onSecondaryTap: isLoggedIn ? null : () => context.push('/login'),
          ),
          _RoleCardData(
            badge: 'PROVIDER HUB',
            title: 'Provider / Lender',
            description:
                'List physical books for sale, rent, or lending, manage fulfillment requests, and track earnings.',
            icon: Icons.storefront_outlined,
            accent: const Color(0xFFB7791F),
            primaryLabel: isLoggedIn && ApiService.isProvider
                ? 'Provider Hub'
                : 'Become a Provider',
            onPrimaryTap: () {
              if (isLoggedIn && ApiService.isProvider) {
                context.go('/provider');
              } else if (isLoggedIn) {
                context.go('/provider');
              } else {
                context.push('/register', extra: UserRole.provider);
              }
            },
            secondaryLabel: isLoggedIn ? null : 'Provider Sign In',
            onSecondaryTap: isLoggedIn
                ? null
                : () => context.push('/login', extra: UserRole.provider),
          ),
        ];

        return Container(
          width: double.infinity,
          color: DSColors.warmIvory,
          padding: EdgeInsets.symmetric(
            vertical: isDesktop ? 44 : 28,
            horizontal: isDesktop ? 32 : 16,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'CHOOSE YOUR EXPERIENCE',
                              style: GoogleFonts.inter(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.3,
                                color: DSColors.mutedTerracotta,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Tailored Access for Every Reader & Provider',
                              style: GoogleFonts.playfairDisplay(
                                fontSize: isDesktop ? 30 : 22,
                                fontWeight: FontWeight.bold,
                                color: DSColors.deepForestGreen,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'Browse the public catalog freely, or sign in with your role to unlock dedicated tools.',
                              style: GoogleFonts.inter(
                                fontSize: isDesktop ? 14 : 13,
                                color: DSColors.textLight,
                                height: 1.45,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isDesktop && !isLoggedIn) ...[
                        const SizedBox(width: 16),
                        OutlinedButton.icon(
                          onPressed: () => context.push('/welcome'),
                          icon: const Icon(Icons.door_front_door_outlined, size: 16),
                          label: Text(
                            'All Sign-In Options',
                            style: GoogleFonts.inter(fontWeight: FontWeight.w600, fontSize: 13),
                          ),
                          style: OutlinedButton.styleFrom(
                            foregroundColor: DSColors.deepForestGreen,
                            side: const BorderSide(color: DSColors.softBorder),
                            backgroundColor: DSColors.paperWhite,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(DSRadius.md),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 22),
                  if (isDesktop)
                    IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < cards.length; i++) ...[
                            Expanded(child: _RoleEntryCard(data: cards[i])),
                            if (i < cards.length - 1) const SizedBox(width: 16),
                          ],
                        ],
                      ),
                    )
                  else if (isTablet)
                    Column(
                      children: [
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _RoleEntryCard(data: cards[0])),
                              const SizedBox(width: 16),
                              Expanded(child: _RoleEntryCard(data: cards[1])),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        IntrinsicHeight(
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(child: _RoleEntryCard(data: cards[2])),
                              const SizedBox(width: 16),
                              Expanded(child: _RoleEntryCard(data: cards[3])),
                            ],
                          ),
                        ),
                      ],
                    )
                  else
                    Column(
                      children: [
                        for (var i = 0; i < cards.length; i++) ...[
                          _RoleEntryCard(data: cards[i]),
                          if (i < cards.length - 1) const SizedBox(height: 12),
                        ],
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _RoleCardData {
  final String badge;
  final String title;
  final String description;
  final IconData icon;
  final Color accent;
  final String primaryLabel;
  final VoidCallback onPrimaryTap;
  final String? secondaryLabel;
  final VoidCallback? onSecondaryTap;

  const _RoleCardData({
    required this.badge,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.primaryLabel,
    required this.onPrimaryTap,
    this.secondaryLabel,
    this.onSecondaryTap,
  });
}

class _RoleEntryCard extends StatefulWidget {
  final _RoleCardData data;
  const _RoleEntryCard({required this.data});

  @override
  State<_RoleEntryCard> createState() => _RoleEntryCardState();
}

class _RoleEntryCardState extends State<_RoleEntryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: DSColors.paperWhite,
          borderRadius: BorderRadius.circular(DSRadius.card),
          border: Border.all(
            color: _hovered ? d.accent.withValues(alpha: 0.45) : DSColors.softBorder,
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: _hovered ? 0.06 : 0.03),
              blurRadius: _hovered ? 16 : 8,
              offset: const Offset(0, 4),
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
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: d.accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(d.icon, color: d.accent, size: 22),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: d.accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        d.badge,
                        style: GoogleFonts.inter(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.6,
                          color: d.accent,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  d.title,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: DSColors.charcoal,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  d.description,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: DSColors.textLight,
                    height: 1.45,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton(
                  onPressed: d.onPrimaryTap,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: d.accent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    d.primaryLabel,
                    style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                ),
                if (d.secondaryLabel != null && d.onSecondaryTap != null)
                  TextButton(
                    onPressed: d.onSecondaryTap,
                    style: TextButton.styleFrom(
                      foregroundColor: d.accent,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    ),
                    child: Text(
                      d.secondaryLabel!,
                      style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w600),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
