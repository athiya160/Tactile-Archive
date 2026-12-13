import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';
import '../../domain/entities/book.dart';

/// Editorial Marketplace Hero Section for The Tactile Archive.
/// Warm ivory & cream canvas with white editorial showcase cards, forest green CTAs,
/// restrained gold accents, live book cover visual stack, and responsive layouts
/// across desktop, tablet, and mobile.
class HomeHeroSection extends StatefulWidget {
  final VoidCallback onExplorePressed;
  final VoidCallback? onExploreCatalogPressed;
  final VoidCallback onSellPressed;
  final List<Book> showcaseBooks;

  const HomeHeroSection({
    super.key,
    required this.onExplorePressed,
    this.onExploreCatalogPressed,
    required this.onSellPressed,
    this.showcaseBooks = const [],
  });

  @override
  State<HomeHeroSection> createState() => _HomeHeroSectionState();
}

class _HomeHeroSectionState extends State<HomeHeroSection> {
  final TextEditingController _heroSearchController = TextEditingController();

  static const _quickTags = [
    'Academic Textbooks',
    'Fiction',
    'Romance',
    'Computer Science',
    'Classics',
    'Rare Finds',
  ];

  static const _fallbackCovers = [
    {
      'title': 'The Architect of Forgotten Dreams',
      'author': 'Julian Thorne',
      'cover': 'assets/books/hero_architect.jpg',
      'tag': 'Featured',
    },
    {
      'title': 'Window into Dawn',
      'author': 'Sarah Penrose',
      'cover': 'assets/books/window_into_dawn.jpg',
      'tag': 'Borrow',
    },
    {
      'title': 'Synthesis: The AI Era',
      'author': 'D. Sterling',
      'cover': 'assets/books/synthesis_ai_era.jpg',
      'tag': 'Buy / Rent',
    },
  ];

  @override
  void dispose() {
    _heroSearchController.dispose();
    super.dispose();
  }

  void _submitSearch(String query) {
    final q = query.trim();
    if (q.isNotEmpty) {
      context.go('/browse?search=${Uri.encodeComponent(q)}');
    } else {
      widget.onExplorePressed();
    }
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = width >= 960;
    final isMobile = width < 640;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFDFBF7), DSColors.warmIvory, Color(0xFFF4EDE0)],
        ),
        border: Border(
          bottom: BorderSide(color: DSColors.softBorder, width: 1),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1240),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 16 : (isDesktop ? 36 : 24),
              vertical: isMobile ? 24 : (isDesktop ? 44 : 32),
            ),
            child: isDesktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        flex: 6,
                        child: _buildLeftContent(context, isMobile, isDesktop),
                      ),
                      const SizedBox(width: 40),
                      Expanded(
                        flex: 5,
                        child: _buildEditorialBookShowcase(context, isDesktop),
                      ),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildLeftContent(context, isMobile, isDesktop),
                      const SizedBox(height: 24),
                      _buildEditorialBookShowcase(context, isDesktop),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildLeftContent(
    BuildContext context,
    bool isMobile,
    bool isDesktop,
  ) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ApiService.authState,
        ApiService.experienceState,
        ApiService.providerState,
      ]),
      builder: (context, _) {
        final isLoggedIn = ApiService.isLoggedIn;
        final isProvider = isLoggedIn && ApiService.isProvider;
        final activeExp = ApiService.activeExperience;

        final String eyebrowText;
        if (!isLoggedIn) {
          eyebrowText = 'THE TACTILE ARCHIVE MARKETPLACE';
        } else if (activeExp == UserType.student) {
          eyebrowText = 'ACADEMIC & COMMUNITY BOOK MARKETPLACE';
        } else {
          eyebrowText = 'CURATED PHYSICAL BOOK MARKETPLACE';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Restrained Gold Eyebrow Pill
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: DSColors.paperWhite,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: DSColors.antiqueGold.withValues(alpha: 0.45),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: DSColors.charcoal.withValues(alpha: 0.03),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.auto_stories_rounded,
                    size: 13,
                    color: DSColors.antiqueGold,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      eyebrowText,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 9.5 : 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: isMobile ? 14 : 18),

            // Marketplace Headline
            Text(
              'Buy, Rent & Borrow\nPhysical Books Around You',
              style: GoogleFonts.playfairDisplay(
                fontSize: isMobile ? 28 : (isDesktop ? 44 : 36),
                height: 1.15,
                color: DSColors.deepForestGreen,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
              ),
            ),
            SizedBox(height: isMobile ? 10 : 14),

            // Subtitle
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 580),
              child: Text(
                'Explore verified new and pre-owned titles, semester textbooks, and rare editions from local readers and independent book providers — protected by escrow & verified exchange hubs.',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 13.5 : 15.5,
                  color: DSColors.textLight,
                  height: 1.55,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 18 : 24),

            // Prominent White Search Bar Card
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 620),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: DSColors.paperWhite,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: DSColors.softBorder, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: DSColors.deepForestGreen.withValues(alpha: 0.06),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 10),
                    const FaIcon(
                      FontAwesomeIcons.magnifyingGlass,
                      size: 15,
                      color: DSColors.deepForestGreen,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _heroSearchController,
                        onChanged: (_) => setState(() {}),
                        onSubmitted: _submitSearch,
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          color: DSColors.charcoal,
                          fontWeight: FontWeight.w500,
                        ),
                        decoration: InputDecoration(
                          hintText: isMobile
                              ? 'Title, author, subject or ISBN...'
                              : 'Search by title, author, subject, or ISBN...',
                          hintStyle: GoogleFonts.inter(
                            fontSize: 13.5,
                            color: DSColors.textMuted,
                          ),
                          border: InputBorder.none,
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 11,
                          ),
                        ),
                      ),
                    ),
                    if (_heroSearchController.text.isNotEmpty)
                      IconButton(
                        tooltip: 'Clear search',
                        onPressed: () {
                          _heroSearchController.clear();
                          setState(() {});
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 18,
                          color: DSColors.textMuted,
                        ),
                        padding: const EdgeInsets.all(6),
                        constraints: const BoxConstraints(),
                      ),
                    const SizedBox(width: 6),
                    ElevatedButton(
                      onPressed: () =>
                          _submitSearch(_heroSearchController.text),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: DSColors.deepForestGreen,
                        foregroundColor: DSColors.paperWhite,
                        padding: EdgeInsets.symmetric(
                          horizontal: isMobile ? 14 : 20,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      child: Text(
                        'Search',
                        style: GoogleFonts.inter(
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Quick Category Discovery Pills
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickTags.map((tag) {
                return InkWell(
                  onTap: () {
                    context.go('/browse?category=${Uri.encodeComponent(tag)}');
                  },
                  borderRadius: BorderRadius.circular(999),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: DSColors.paperWhite,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: DSColors.softBorder),
                    ),
                    child: Text(
                      tag,
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: DSColors.charcoal,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: isMobile ? 20 : 24),

            // Primary Marketplace CTA Actions
            Wrap(
              spacing: 12,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ElevatedButton.icon(
                  onPressed: widget.onExplorePressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: DSColors.paperWhite,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 18 : 24,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 2,
                    shadowColor: DSColors.deepForestGreen.withValues(
                      alpha: 0.25,
                    ),
                  ),
                  icon: const FaIcon(FontAwesomeIcons.compass, size: 14),
                  label: Text(
                    'Browse Books',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),

                OutlinedButton.icon(
                  onPressed:
                      widget.onExploreCatalogPressed ?? widget.onExplorePressed,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DSColors.deepForestGreen,
                    backgroundColor: DSColors.paperWhite,
                    side: const BorderSide(
                      color: DSColors.deepForestGreen,
                      width: 1.3,
                    ),
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 18 : 22,
                      vertical: 14,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.auto_stories_outlined, size: 17),
                  label: Text(
                    'Explore Catalog',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 14,
                    ),
                  ),
                ),

                if (isProvider)
                  OutlinedButton.icon(
                    onPressed: () => context.go('/provider'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: const Color(0xFF925E0C),
                      backgroundColor: DSColors.warmGoldLight,
                      side: BorderSide(
                        color: DSColors.antiqueGold.withValues(alpha: 0.7),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 16 : 20,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.storefront_outlined, size: 17),
                    label: Text(
                      'Manage Store',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildEditorialBookShowcase(BuildContext context, bool isDesktop) {
    final liveBooks = widget.showcaseBooks.take(3).toList();

    return Container(
      padding: EdgeInsets.all(isDesktop ? 22 : 16),
      decoration: BoxDecoration(
        color: DSColors.paperWhite,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: DSColors.softBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: DSColors.deepForestGreen.withValues(alpha: 0.06),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const HeroEditorialImage(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: DSColors.antiqueGold,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'FEATURED ARCHIVE SHELF',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: DSColors.deepForestGreen,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              InkWell(
                onTap: widget.onExplorePressed,
                child: Text(
                  'See all →',
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (liveBooks.isNotEmpty)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < liveBooks.length; i++) ...[
                  Expanded(
                    child: _HeroBookPreviewTile(
                      title: liveBooks[i].title,
                      author: liveBooks[i].author,
                      coverUrl: liveBooks[i].coverUrl,
                      tag: liveBooks[i].listingType == ListingType.forRent
                          ? 'Rent'
                          : (liveBooks[i].price <= 0 ? 'Borrow' : 'Buy'),
                      priceLabel: liveBooks[i].price <= 0
                          ? 'Free Borrow'
                          : '₹${liveBooks[i].price.toStringAsFixed(0)}',
                      onTap: () => context.go('/book/${liveBooks[i].id}'),
                    ),
                  ),
                  if (i < liveBooks.length - 1) const SizedBox(width: 12),
                ],
              ],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (int i = 0; i < _fallbackCovers.length; i++) ...[
                  Expanded(
                    child: _HeroBookPreviewTile(
                      title: _fallbackCovers[i]['title']!,
                      author: _fallbackCovers[i]['author']!,
                      coverUrl: _fallbackCovers[i]['cover']!,
                      tag: _fallbackCovers[i]['tag']!,
                      priceLabel: _fallbackCovers[i]['tag']!,
                      onTap: widget.onExplorePressed,
                    ),
                  ),
                  if (i < _fallbackCovers.length - 1) const SizedBox(width: 12),
                ],
              ],
            ),
        ],
      ),
    );
  }
}

class _HeroBookPreviewTile extends StatelessWidget {
  final String title;
  final String author;
  final String coverUrl;
  final String tag;
  final String priceLabel;
  final VoidCallback onTap;

  const _HeroBookPreviewTile({
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.tag,
    required this.priceLabel,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 2 / 3,
            child: BookImageContainer(
              imageUrl: coverUrl,
              badge: DSBadge(
                text: tag,
                backgroundColor: DSColors.deepForestGreen,
                textColor: DSColors.paperWhite,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.playfairDisplay(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: DSColors.charcoal,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            author,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(fontSize: 10.5, color: DSColors.textMuted),
          ),
          const SizedBox(height: 3),
          Text(
            priceLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: DSColors.deepForestGreen,
            ),
          ),
        ],
      ),
    );
  }
}

/// Editorial bookshop showcase image displayed inside [HomeHeroSection]
/// on both Android and Web using a locally bundled asset with responsive
/// cropping and a forest-green editorial fallback.
class HeroEditorialImage extends StatelessWidget {
  final String assetPath;

  const HeroEditorialImage({
    super.key,
    this.assetPath = 'assets/images/hero.png',
  });

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: DSColors.deepForestGreen,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: DSColors.softBorder, width: 1),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Image.asset(
              assetPath,
              fit: BoxFit.cover,
              alignment: const Alignment(0, 0.15),
              errorBuilder: (context, error, stackTrace) => _buildFallback(),
            ),
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      DSColors.deepForestGreen.withValues(alpha: 0.22),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFallback() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [DSColors.deepForestGreen, Color(0xFF142A22)],
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: DSColors.antiqueGold.withValues(alpha: 0.16),
                  border: Border.all(
                    color: DSColors.antiqueGold.withValues(alpha: 0.45),
                  ),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  size: 28,
                  color: DSColors.antiqueGold,
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'THE TACTILE ARCHIVE',
                style: GoogleFonts.inter(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.2,
                  color: DSColors.paperWhite,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
