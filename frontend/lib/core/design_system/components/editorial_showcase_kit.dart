import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../tokens/ds_colors.dart';

/// Smooth staggered entrance animation (fade + slight vertical slide) that
/// respects reduced-motion accessibility settings and widget tests cleanly.
class EditorialFadeSlide extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double offsetY;
  final int durationMs;

  const EditorialFadeSlide({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.offsetY = 14,
    this.durationMs = 420,
  });

  @override
  State<EditorialFadeSlide> createState() => _EditorialFadeSlideState();
}

class _EditorialFadeSlideState extends State<EditorialFadeSlide> {
  bool _visible = false;
  bool _scheduled = false;

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || _isWidgetTest) {
      _visible = true;
      return;
    }
    if (!_scheduled) {
      _scheduled = true;
      if (widget.delayMs <= 0) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _visible = true);
        });
      } else {
        Future.delayed(Duration(milliseconds: widget.delayMs), () {
          if (mounted) setState(() => _visible = true);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || _isWidgetTest) {
      return widget.child;
    }

    return AnimatedOpacity(
      opacity: _visible ? 1.0 : 0.0,
      duration: Duration(milliseconds: widget.durationMs),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        offset: _visible ? Offset.zero : Offset(0, widget.offsetY / 260),
        duration: Duration(milliseconds: widget.durationMs),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Interactive hover card providing smooth elevation lift and antique-gold
/// border highlight across marketplace cards and info panels.
class EditorialHoverLiftCard extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final Color backgroundColor;
  final Color borderColor;
  final Color hoverBorderColor;

  const EditorialHoverLiftCard({
    super.key,
    required this.child,
    this.onTap,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.backgroundColor = DSColors.paperWhite,
    this.borderColor = DSColors.softBorder,
    this.hoverBorderColor = DSColors.warmGold,
  });

  @override
  State<EditorialHoverLiftCard> createState() => _EditorialHoverLiftCardState();
}

class _EditorialHoverLiftCardState extends State<EditorialHoverLiftCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    final card = AnimatedContainer(
      duration: Duration(milliseconds: reduceMotion ? 0 : 180),
      curve: Curves.easeOutCubic,
      transform: !reduceMotion && _hovered
          ? Matrix4.translationValues(0, -4, 0)
          : Matrix4.identity(),
      padding: widget.padding,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: widget.borderRadius,
        border: Border.all(
          color: _hovered ? widget.hoverBorderColor : widget.borderColor,
          width: _hovered ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: DSColors.deepForestGreen.withValues(
              alpha: _hovered ? 0.10 : 0.04,
            ),
            blurRadius: _hovered ? 22 : 10,
            offset: Offset(0, _hovered ? 8 : 3),
          ),
        ],
      ),
      child: widget.child,
    );

    return MouseRegion(
      cursor: widget.onTap != null
          ? SystemMouseCursors.click
          : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: widget.onTap != null
          ? InkWell(
              onTap: widget.onTap,
              borderRadius: widget.borderRadius,
              child: card,
            )
          : card,
    );
  }
}

/// Deep-forest-green architectural banner with blended sunlit-library artwork,
/// warm antique-gold accents, and crisp serif editorial typography.
class EditorialHeroBanner extends StatelessWidget {
  final String eyebrow;
  final String title;
  final String subtitle;
  final IconData emblemIcon;
  final List<String> trustBadges;
  final List<Widget> actions;
  final Widget? bottomChild;

  const EditorialHeroBanner({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    this.emblemIcon = Icons.auto_stories_rounded,
    this.trustBadges = const [],
    this.actions = const [],
    this.bottomChild,
  });

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1E3A2F), Color(0xFF152A21)],
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: Opacity(
              opacity: 0.14,
              child: Image.asset(
                'assets/images/hero.png',
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ),
          ),
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF172D24).withValues(alpha: 0.94),
                      const Color(0xFF1E3A2F).withValues(alpha: 0.72),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1200),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : 32,
                  vertical: isMobile ? 28 : 42,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: DSColors.warmGold.withValues(alpha: 0.18),
                            border: Border.all(
                              color: DSColors.warmGold.withValues(alpha: 0.7),
                            ),
                          ),
                          child: Icon(
                            emblemIcon,
                            size: 16,
                            color: DSColors.warmGold,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: DSColors.warmGold.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Text(
                              eyebrow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.inter(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.1,
                                color: const Color(0xFFF6E7B8),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: isMobile ? 28 : 42,
                        fontWeight: FontWeight.w800,
                        height: 1.12,
                        color: Colors.white,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 10),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: Text(
                        subtitle,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 13.5 : 15,
                          height: 1.55,
                          color: Colors.white.withValues(alpha: 0.84),
                        ),
                      ),
                    ),
                    if (trustBadges.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: trustBadges
                            .map(
                              (label) => Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 11,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.1),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.18),
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: GoogleFonts.inter(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: const Color(0xFFF9F4E8),
                                  ),
                                ),
                              ),
                            )
                            .toList(),
                      ),
                    ],
                    if (actions.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Wrap(spacing: 12, runSpacing: 10, children: actions),
                    ],
                    if (bottomChild != null) ...[
                      const SizedBox(height: 22),
                      bottomChild!,
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Three-pillar marketplace promise strip highlighting Buy, Rent (save up to
/// 75%), and Free Community Borrow options with interactive exploration routes.
class MarketplaceModePromiseBar extends StatelessWidget {
  final ValueChanged<String>? onSelectListingType;

  const MarketplaceModePromiseBar({super.key, this.onSelectListingType});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isMobile = width < 720;

    final cards = [
      (
        icon: Icons.shopping_bag_outlined,
        badge: 'OWN FOREVER',
        title: 'Buy Verified Editions',
        subtitle: 'Crisp new & pre-owned print copies at fair community value.',
        color: DSColors.deepForestGreen,
        bg: const Color(0xFFE9F2ED),
        type: 'forSale',
      ),
      (
        icon: Icons.schedule_rounded,
        badge: 'SAVE UP TO 75%',
        title: 'Rent Weekly or Semester',
        subtitle:
            'Flexible textbook & bestseller rentals starting from ₹2/week.',
        color: const Color(0xFFB45309),
        bg: const Color(0xFFFEF3DC),
        type: 'forRent',
      ),
      (
        icon: Icons.volunteer_activism_outlined,
        badge: '₹0 LENDING',
        title: 'Borrow Locally Free',
        subtitle: 'Pick up peer-shared books at verified campus & metro hubs.',
        color: const Color(0xFF2E7D32),
        bg: const Color(0xFFE6F4EA),
        type: 'donate',
      ),
    ];

    Widget buildTile(
      ({
        Color bg,
        Color color,
        IconData icon,
        String badge,
        String subtitle,
        String title,
        String type,
      })
      c,
    ) {
      return EditorialHoverLiftCard(
        padding: const EdgeInsets.all(16),
        onTap: () {
          if (onSelectListingType != null) {
            onSelectListingType!(c.type);
          } else {
            context.go('/browse');
          }
        },
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: c.bg,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(c.icon, size: 20, color: c.color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    c.badge,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.9,
                      color: c.color,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    c.title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: DSColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    c.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      height: 1.4,
                      color: DSColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: isMobile
            ? Column(
                children: cards
                    .map(
                      (c) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: buildTile(c),
                      ),
                    )
                    .toList(),
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (int i = 0; i < cards.length; i++) ...[
                    Expanded(child: buildTile(cards[i])),
                    if (i < cards.length - 1) const SizedBox(width: 14),
                  ],
                ],
              ),
      ),
    );
  }
}

/// Editorial bounded card for guest prompts on Cart & Saved Books pages.
class EditorialGuestAuthCard extends StatelessWidget {
  final IconData icon;
  final String eyebrow;
  final String title;
  final String subtitle;

  const EditorialGuestAuthCard({
    super.key,
    required this.icon,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: DSColors.warmIvory,
      width: double.infinity,
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 36),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 500),
            child: EditorialFadeSlide(
              child: Container(
                padding: const EdgeInsets.all(32),
                decoration: BoxDecoration(
                  color: DSColors.paperWhite,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: DSColors.warmGold.withValues(alpha: 0.45),
                    width: 1.1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: DSColors.deepForestGreen.withValues(alpha: 0.08),
                      blurRadius: 28,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: DSColors.deepForestGreen,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: DSColors.warmGold,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(icon, color: DSColors.warmGold, size: 30),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      eyebrow,
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                        color: const Color(0xFFB45309),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      subtitle,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        height: 1.55,
                        color: DSColors.textLight,
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () => context.push('/login'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DSColors.deepForestGreen,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                        child: Text(
                          'Sign In',
                          style: GoogleFonts.inter(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton(
                          onPressed: () => context.push('/register'),
                          child: Text(
                            'Create Account',
                            style: GoogleFonts.inter(
                              color: DSColors.deepForestGreen,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        const Text(
                          '•',
                          style: TextStyle(color: DSColors.textMuted),
                        ),
                        TextButton(
                          onPressed: () => context.go('/browse'),
                          child: Text(
                            'Browse Catalog',
                            style: GoogleFonts.inter(
                              color: const Color(0xFFB45309),
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
