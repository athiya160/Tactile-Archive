import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../domain/entities/book.dart';
import '../bloc/home_bloc.dart';

/// Interactive Buy, Rent, and Borrow discovery section on the shared homepage.
/// Presents three visually distinct mode cards above the interactive filter
/// strip using real catalog books without fake pricing or mock inventory.
class HomeTransactionModesSection extends StatefulWidget {
  final List<Book> books;

  const HomeTransactionModesSection({super.key, required this.books});

  @override
  State<HomeTransactionModesSection> createState() =>
      _HomeTransactionModesSectionState();
}

class _HomeTransactionModesSectionState
    extends State<HomeTransactionModesSection> {
  String _selectedMode = 'all'; // all, buy, rent, borrow

  bool _matchesMode(Book b, String mode) {
    switch (mode) {
      case 'buy':
        return b.canBuy ||
            (b.listingType == ListingType.forSale && b.price > 0);
      case 'rent':
        return b.canRent || b.listingType == ListingType.forRent;
      case 'borrow':
        return b.canBorrow ||
            b.listingType == ListingType.donate ||
            b.price == 0;
      default:
        return true;
    }
  }

  String _browseRouteForMode(String mode) {
    switch (mode) {
      case 'buy':
        return '/browse?listingType=forSale';
      case 'rent':
        return '/browse?listingType=forRent';
      case 'borrow':
        return '/browse?listingType=donate';
      default:
        return '/browse?scope=all';
    }
  }

  String _availabilityLabel(Book b) {
    if (_selectedMode == 'rent') return 'Rent';
    if (_selectedMode == 'borrow') return 'Borrow';
    if (_selectedMode == 'buy') return 'Buy';
    if (b.listingType == ListingType.forRent) return 'Rent';
    if (b.price == 0 || b.listingType == ListingType.donate) return 'Borrow';
    return 'Buy';
  }

  @override
  Widget build(BuildContext context) {
    if (widget.books.isEmpty) return const SizedBox.shrink();

    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 640;
    final isDesktop = screenWidth >= 900;
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final filtered = widget.books
        .where((b) => _matchesMode(b, _selectedMode))
        .take(10)
        .toList();

    final modes = const [
      {'id': 'all', 'label': 'All Editions', 'icon': Icons.apps_rounded},
      {'id': 'buy', 'label': 'Buy Books', 'icon': Icons.shopping_bag_outlined},
      {'id': 'rent', 'label': 'Rent Books', 'icon': Icons.schedule_outlined},
      {
        'id': 'borrow',
        'label': 'Borrow Locally',
        'icon': Icons.volunteer_activism_outlined,
      },
    ];

    final modeCards = [
      _ModeCardSpec(
        id: 'buy',
        eyebrow: 'OWN FOREVER',
        title: 'Buy Editions',
        description:
            'Purchase verified new and pre-owned physical copies from local readers and providers.',
        icon: FontAwesomeIcons.bagShopping,
        accent: DSColors.deepForestGreen,
        tint: DSColors.softMint,
        ctaLabel: 'Browse Purchases',
      ),
      _ModeCardSpec(
        id: 'rent',
        eyebrow: 'FLEXIBLE TERMS',
        title: 'Rent Textbooks',
        description:
            'Rent semester textbooks and study references at affordable rates with escrow protection.',
        icon: FontAwesomeIcons.calendarCheck,
        accent: const Color(0xFF925E0C),
        tint: DSColors.warmGoldLight,
        ctaLabel: 'Browse Rentals',
      ),
      _ModeCardSpec(
        id: 'borrow',
        eyebrow: 'ZERO-FEE SWAPS',
        title: 'Community Borrow',
        description:
            'Borrow community-shared titles through nearby exchange hubs with transparent handoffs.',
        icon: FontAwesomeIcons.handHoldingHeart,
        accent: DSColors.mutedTerracotta,
        tint: const Color(0xFFFBE9E7),
        ctaLabel: 'Browse Borrowable',
      ),
    ];

    return Container(
      width: double.infinity,
      color: DSColors.warmIvory,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 22 : 38,
        horizontal: isMobile ? 16 : 32,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          padding: EdgeInsets.all(isMobile ? 18 : 28),
          decoration: BoxDecoration(
            color: DSColors.paperWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: DSColors.softBorder),
            boxShadow: [
              BoxShadow(
                color: DSColors.charcoal.withValues(alpha: 0.04),
                blurRadius: 18,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Section Header
              Wrap(
                spacing: 16,
                runSpacing: 12,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.end,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'FLEXIBLE ACCESS MODES',
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                          color: DSColors.mutedTerracotta,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Buy, Rent & Borrow Discovery',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isMobile ? 22 : 28,
                          fontWeight: FontWeight.w700,
                          color: DSColors.deepForestGreen,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Choose how you read: own a copy, rent for a semester, or borrow locally.',
                        style: GoogleFonts.inter(
                          fontSize: 13.5,
                          color: DSColors.textLight,
                        ),
                      ),
                    ],
                  ),
                  ElevatedButton.icon(
                    onPressed: () =>
                        context.go(_browseRouteForMode(_selectedMode)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DSColors.deepForestGreen,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 11,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.explore_outlined, size: 16),
                    label: Text(
                      'Explore in Catalog',
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),

              // 3 Visually Distinct Buy / Rent / Borrow Mode Cards
              if (isDesktop)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < modeCards.length; i++) ...[
                        Expanded(
                          child: _ModeFeatureCard(
                            spec: modeCards[i],
                            count: widget.books
                                .where((b) => _matchesMode(b, modeCards[i].id))
                                .length,
                            isSelected: _selectedMode == modeCards[i].id,
                            reduceMotion: reduceMotion,
                            onSelect: () =>
                                setState(() => _selectedMode = modeCards[i].id),
                            onBrowse: () => context.go(
                              _browseRouteForMode(modeCards[i].id),
                            ),
                          ),
                        ),
                        if (i < modeCards.length - 1) const SizedBox(width: 14),
                      ],
                    ],
                  ),
                )
              else
                Column(
                  children: [
                    for (var i = 0; i < modeCards.length; i++) ...[
                      _ModeFeatureCard(
                        spec: modeCards[i],
                        count: widget.books
                            .where((b) => _matchesMode(b, modeCards[i].id))
                            .length,
                        isSelected: _selectedMode == modeCards[i].id,
                        reduceMotion: reduceMotion,
                        onSelect: () =>
                            setState(() => _selectedMode = modeCards[i].id),
                        onBrowse: () =>
                            context.go(_browseRouteForMode(modeCards[i].id)),
                      ),
                      if (i < modeCards.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                ),
              const SizedBox(height: 20),

              // Mode Selector Chips
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: modes.map((mode) {
                    final id = mode['id'] as String;
                    final label = mode['label'] as String;
                    final icon = mode['icon'] as IconData;
                    final isSelected = _selectedMode == id;
                    final count = widget.books
                        .where((b) => _matchesMode(b, id))
                        .length;

                    return Padding(
                      padding: const EdgeInsets.only(right: 10),
                      child: InkWell(
                        onTap: () => setState(() => _selectedMode = id),
                        borderRadius: BorderRadius.circular(999),
                        child: AnimatedContainer(
                          duration: Duration(
                            milliseconds: reduceMotion ? 0 : 180,
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? DSColors.deepForestGreen
                                : DSColors.warmIvory,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: isSelected
                                  ? DSColors.deepForestGreen
                                  : DSColors.softBorder,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 15,
                                color: isSelected
                                    ? Colors.white
                                    : DSColors.deepForestGreen,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                '$label ($count)',
                                style: GoogleFonts.inter(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                  color: isSelected
                                      ? Colors.white
                                      : DSColors.charcoal,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 20),

              if (filtered.isEmpty)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: DSColors.warmIvory,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: DSColors.softBorder),
                  ),
                  child: Column(
                    children: [
                      Text(
                        'No listings currently match this mode.',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: DSColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () => setState(() => _selectedMode = 'all'),
                        child: const Text('Show All Editions'),
                      ),
                    ],
                  ),
                )
              else
                SizedBox(
                  height: isMobile ? 355 : 390,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(width: isMobile ? 12 : 16),
                    itemBuilder: (context, index) {
                      final book = filtered[index];
                      return EditorialBookCard(
                        title: book.title,
                        author: book.author,
                        price: book.price,
                        imageUrl: book.coverUrl,
                        condition: book.conditionVerification,
                        availability: _availabilityLabel(book),
                        providerName:
                            book.providerName ??
                            (book.publisher.isNotEmpty
                                ? book.publisher
                                : 'The Tactile Archive'),
                        rating: book.rating,
                        reviewCount: book.totalReviews,
                        isFavorite: book.isFavorite,
                        width: isMobile ? 170 : 192,
                        imageHeight: isMobile ? 150 : 172,
                        onTap: () => context.go('/book/${book.id}'),
                        onFavoriteToggle: () {
                          context.read<HomeBloc>().add(
                            HomeFavoriteToggled(book.id),
                          );
                        },
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ModeCardSpec {
  final String id;
  final String eyebrow;
  final String title;
  final String description;
  final dynamic icon;
  final Color accent;
  final Color tint;
  final String ctaLabel;

  const _ModeCardSpec({
    required this.id,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.icon,
    required this.accent,
    required this.tint,
    required this.ctaLabel,
  });
}

class _ModeFeatureCard extends StatefulWidget {
  final _ModeCardSpec spec;
  final int count;
  final bool isSelected;
  final bool reduceMotion;
  final VoidCallback onSelect;
  final VoidCallback onBrowse;

  const _ModeFeatureCard({
    required this.spec,
    required this.count,
    required this.isSelected,
    required this.reduceMotion,
    required this.onSelect,
    required this.onBrowse,
  });

  @override
  State<_ModeFeatureCard> createState() => _ModeFeatureCardState();
}

class _ModeFeatureCardState extends State<_ModeFeatureCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final spec = widget.spec;
    final active = widget.isSelected || _hovered;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onSelect,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: Duration(milliseconds: widget.reduceMotion ? 0 : 180),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.isSelected
                ? spec.tint.withValues(alpha: 0.45)
                : DSColors.warmIvory,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: active ? spec.accent : DSColors.softBorder,
              width: widget.isSelected ? 1.5 : 1,
            ),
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
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: spec.tint,
                          borderRadius: BorderRadius.circular(11),
                          border: Border.all(
                            color: spec.accent.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Center(
                          child: FaIcon(
                            spec.icon,
                            size: 16,
                            color: spec.accent,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: DSColors.paperWhite,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: DSColors.softBorder),
                        ),
                        child: Text(
                          '${widget.count} listed',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            color: spec.accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    spec.eyebrow,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                      color: spec.accent,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    spec.title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 17.5,
                      fontWeight: FontWeight.w700,
                      color: DSColors.charcoal,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    spec.description,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: DSColors.textLight,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              InkWell(
                onTap: widget.onBrowse,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        spec.ctaLabel,
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: spec.accent,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: spec.accent,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
