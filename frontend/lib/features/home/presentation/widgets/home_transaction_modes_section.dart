import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../domain/entities/book.dart';
import '../bloc/home_bloc.dart';

/// Interactive Buy, Rent, and Borrow discovery section on the shared homepage.
/// Filters real catalog books cleanly by transaction capability without fake data.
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

    final isMobile = MediaQuery.of(context).size.width < 640;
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

    return Container(
      width: double.infinity,
      color: DSColors.warmIvory,
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 22 : 36,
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
                color: DSColors.charcoal.withValues(alpha: 0.03),
                blurRadius: 16,
                offset: const Offset(0, 4),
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
                        'Switch between purchasing, short-term renting, or borrowing from verified community members.',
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
              const SizedBox(height: 18),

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
                          duration: const Duration(milliseconds: 180),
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
                  height: isMobile ? 348 : 385,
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
