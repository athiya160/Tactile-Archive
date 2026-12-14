import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';
import '../../domain/entities/book.dart';

/// Editorial Marketplace Hero Section for The Tactile Archive.
/// Split layout combining warm-ivory editorial typography, live search, category
/// chips, and role-aware actions on the left with a subtly animated layered
/// book showcase and bookstore highlight cards on the right.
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

class _HomeHeroSectionState extends State<HomeHeroSection>
    with SingleTickerProviderStateMixin {
  final TextEditingController _heroSearchController = TextEditingController();
  late final AnimationController _ambientController;
  late final Animation<double> _floatAnimation;
  bool _ambientStarted = false;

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

  bool get _isWidgetTest =>
      WidgetsBinding.instance.runtimeType.toString().contains('Test');

  @override
  void initState() {
    super.initState();
    _ambientController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    );
    _floatAnimation = CurvedAnimation(
      parent: _ambientController,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (reduceMotion || _isWidgetTest) {
      if (_ambientController.isAnimating) {
        _ambientController.stop();
      }
      _ambientStarted = false;
    } else if (!_ambientStarted) {
      _ambientStarted = true;
      _ambientController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _ambientController.dispose();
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
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFDFBF7), Color(0xFFFAF6EE), Color(0xFFF2EBDC)],
        ),
        border: Border(
          bottom: BorderSide(color: DSColors.softBorder, width: 1),
        ),
      ),
      child: Stack(
        children: [
          if (isDesktop) ...[
            const Positioned.fill(
              child: HeroEditorialImage(
                fullBleed: true,
                alignment: Alignment(0.28, 0.12),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      stops: [0.0, 0.38, 0.56, 0.78, 1.0],
                      colors: [
                        Color(0xFFFAF6EE),
                        Color(0xF6FAF6EE),
                        Color(0xCCFAF6EE),
                        Color(0x45FAF6EE),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      stops: [0.0, 0.16, 0.85, 1.0],
                      colors: [
                        Color(0x66FAF6EE),
                        Colors.transparent,
                        Colors.transparent,
                        Color(0x88F4EDE0),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ] else
            Positioned(
              right: -40,
              top: -30,
              child: IgnorePointer(
                child: Container(
                  width: 240,
                  height: 240,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: RadialGradient(
                      colors: [
                        DSColors.softMint.withValues(alpha: 0.55),
                        DSColors.antiqueGold.withValues(alpha: 0.08),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1240),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isMobile ? 16 : (isDesktop ? 40 : 24),
                  vertical: isMobile ? 22 : (isDesktop ? 52 : 30),
                ),
                child: isDesktop
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Expanded(
                            flex: 7,
                            child: _EntranceMotion(
                              reduceMotion: reduceMotion,
                              offsetY: 16,
                              durationMs: 420,
                              child: _buildLeftContent(
                                context,
                                isMobile,
                                isDesktop,
                                reduceMotion,
                              ),
                            ),
                          ),
                          const SizedBox(width: 32),
                          Expanded(
                            flex: 5,
                            child: Align(
                              alignment: Alignment.bottomRight,
                              child: _EntranceMotion(
                                reduceMotion: reduceMotion,
                                offsetY: 22,
                                durationMs: 560,
                                child: _buildEditorialBookShowcase(
                                  context,
                                  isDesktop,
                                  isMobile,
                                  reduceMotion,
                                ),
                              ),
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _EntranceMotion(
                            reduceMotion: reduceMotion,
                            offsetY: 12,
                            durationMs: 380,
                            child: _buildLeftContent(
                              context,
                              isMobile,
                              isDesktop,
                              reduceMotion,
                            ),
                          ),
                          const SizedBox(height: 22),
                          _EntranceMotion(
                            reduceMotion: reduceMotion,
                            offsetY: 16,
                            durationMs: 500,
                            child: _buildEditorialBookShowcase(
                              context,
                              isDesktop,
                              isMobile,
                              reduceMotion,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLeftContent(
    BuildContext context,
    bool isMobile,
    bool isDesktop,
    bool reduceMotion,
  ) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ApiService.authState,
        ApiService.userTypeState,
        ApiService.experienceState,
        ApiService.providerState,
      ]),
      builder: (context, _) {
        final isLoggedIn = ApiService.isLoggedIn;
        final isProvider = isLoggedIn && ApiService.isProvider;
        final isStudent = isLoggedIn && ApiService.userType == UserType.student;

        final String eyebrowText;
        if (!isLoggedIn) {
          eyebrowText = 'ONE WORLD · THREE WAYS TO READ';
        } else if (isStudent) {
          eyebrowText = 'ACADEMIC & COMMUNITY BOOK MARKETPLACE';
        } else {
          eyebrowText = 'ONE WORLD · THREE WAYS TO READ';
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Editorial Eyebrow Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
              decoration: BoxDecoration(
                color: DSColors.paperWhite,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: DSColors.antiqueGold.withValues(alpha: 0.5),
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
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      eyebrowText,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: isMobile ? 9.5 : 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(height: isMobile ? 14 : 18),

            // Editorial Marketplace Headline with Gold Highlight Word
            Text.rich(
              TextSpan(
                style: GoogleFonts.playfairDisplay(
                  fontSize: isMobile ? 31 : (isDesktop ? 50 : 38),
                  height: 1.08,
                  color: DSColors.deepForestGreen,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.7,
                ),
                children: const [
                  TextSpan(text: 'Discover, Borrow & Share\n'),
                  TextSpan(
                    text: 'Books',
                    style: TextStyle(color: Color(0xFFC59B43)),
                  ),
                  TextSpan(text: ' Around You'),
                ],
              ),
            ),
            SizedBox(height: isMobile ? 12 : 16),

            // Supporting Marketplace Copy
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 530),
              child: Text(
                'Explore verified new and pre-owned print editions, semester textbooks, and rare finds from local readers and independent providers — protected by escrow and neighborhood exchange hubs.',
                style: GoogleFonts.inter(
                  fontSize: isMobile ? 13.5 : 15,
                  color: DSColors.charcoal.withValues(alpha: 0.78),
                  height: 1.58,
                ),
              ),
            ),
            SizedBox(height: isMobile ? 18 : 24),

            // Sleek Pill Search Bar Card
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                decoration: BoxDecoration(
                  color: DSColors.paperWhite.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: DSColors.softBorder, width: 1.2),
                  boxShadow: [
                    BoxShadow(
                      color: DSColors.deepForestGreen.withValues(alpha: 0.08),
                      blurRadius: 22,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 14),
                    const FaIcon(
                      FontAwesomeIcons.magnifyingGlass,
                      size: 14,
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
                          horizontal: isMobile ? 16 : 22,
                          vertical: 13,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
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

            // Interactive Category Discovery Chips
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _quickTags.map((tag) {
                return _QuickCategoryPill(
                  label: tag,
                  reduceMotion: reduceMotion,
                  onTap: () {
                    context.go('/browse?category=${Uri.encodeComponent(tag)}');
                  },
                );
              }).toList(),
            ),
            SizedBox(height: isMobile ? 20 : 24),

            // Pill Marketplace CTAs (matching ParadiseBookHub aesthetic while keeping all actions)
            Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (!isLoggedIn) ...[
                  ElevatedButton.icon(
                    onPressed: () => context.push('/register'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DSColors.deepForestGreen,
                      foregroundColor: DSColors.paperWhite,
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 18 : 24,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                      elevation: 2,
                      shadowColor: DSColors.deepForestGreen.withValues(
                        alpha: 0.25,
                      ),
                    ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 16),
                    label: Text(
                      'Get Started',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                  OutlinedButton(
                    onPressed: () => context.push('/login'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DSColors.deepForestGreen,
                      backgroundColor: DSColors.paperWhite.withValues(
                        alpha: 0.94,
                      ),
                      side: const BorderSide(
                        color: DSColors.softBorder,
                        width: 1.3,
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 18 : 22,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    child: Text(
                      'Sign In',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ] else
                  ElevatedButton.icon(
                    onPressed: widget.onExplorePressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DSColors.deepForestGreen,
                      foregroundColor: DSColors.paperWhite,
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 20 : 26,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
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

                if (!isLoggedIn)
                  OutlinedButton.icon(
                    onPressed: widget.onExplorePressed,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: DSColors.deepForestGreen,
                      backgroundColor: DSColors.warmGoldLight.withValues(
                        alpha: 0.85,
                      ),
                      side: BorderSide(
                        color: DSColors.antiqueGold.withValues(alpha: 0.65),
                      ),
                      padding: EdgeInsets.symmetric(
                        horizontal: isMobile ? 16 : 20,
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    icon: const FaIcon(
                      FontAwesomeIcons.compass,
                      size: 13,
                      color: DSColors.deepForestGreen,
                    ),
                    label: Text(
                      'Browse Books',
                      style: GoogleFonts.inter(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                  ),

                TextButton.icon(
                  onPressed:
                      widget.onExploreCatalogPressed ?? widget.onExplorePressed,
                  style: TextButton.styleFrom(
                    foregroundColor: DSColors.deepForestGreen,
                    padding: EdgeInsets.symmetric(
                      horizontal: isMobile ? 10 : 14,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.auto_stories_outlined, size: 17),
                  label: Text(
                    'Explore Catalog',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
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
                        vertical: 15,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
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
            const SizedBox(height: 18),

            // Subtle Inline Hero Highlights (matching ParadiseBookHub hero footer)
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: const [
                _HeroInlineTrustItem(
                  icon: FontAwesomeIcons.repeat,
                  label: 'Rent, borrow or buy',
                ),
                _HeroInlineTrustItem(
                  icon: Icons.verified_user_outlined,
                  label: 'Escrow protected',
                ),
                _HeroInlineTrustItem(
                  icon: FontAwesomeIcons.peopleGroup,
                  label: 'Connect with local book lovers',
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _buildEditorialBookShowcase(
    BuildContext context,
    bool isDesktop,
    bool isMobile,
    bool reduceMotion,
  ) {
    final liveBooks = widget.showcaseBooks.take(3).toList();

    Widget buildClothTile(int index) {
      if (liveBooks.isNotEmpty) {
        final b = liveBooks[index];
        return _HeroBookPreviewTile(
          title: b.title,
          author: b.author,
          coverUrl: b.coverUrl,
          tag: b.listingType == ListingType.forRent
              ? 'Rent'
              : (b.price <= 0 ? 'Borrow' : 'Buy'),
          priceLabel: b.price <= 0
              ? 'Free Borrow'
              : '₹${b.price.toStringAsFixed(0)}',
          variantIndex: index,
          reduceMotion: reduceMotion,
          onTap: () => context.go('/book/${b.id}'),
        );
      }
      final fallback = _fallbackCovers[index];
      return _HeroBookPreviewTile(
        title: fallback['title']!,
        author: fallback['author']!,
        coverUrl: fallback['cover']!,
        tag: fallback['tag']!,
        priceLabel: fallback['tag']!,
        variantIndex: index,
        reduceMotion: reduceMotion,
        onTap: widget.onExplorePressed,
      );
    }

    final tileCount = liveBooks.isNotEmpty
        ? liveBooks.length
        : _fallbackCovers.length;

    final spotlightCard = Container(
      constraints: BoxConstraints(maxWidth: isDesktop ? 390 : double.infinity),
      padding: EdgeInsets.all(isDesktop ? 16 : 14),
      decoration: BoxDecoration(
        color: DSColors.paperWhite.withValues(alpha: isDesktop ? 0.92 : 0.98),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: DSColors.antiqueGold.withValues(alpha: 0.35),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: DSColors.deepForestGreen.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              // Circular forest-green seal inspired by PageStory badge
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: DSColors.deepForestGreen,
                  shape: BoxShape.circle,
                  border: Border.all(color: DSColors.antiqueGold, width: 1.2),
                ),
                child: const Icon(
                  Icons.auto_stories_rounded,
                  size: 16,
                  color: DSColors.antiqueGold,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'FEATURED ARCHIVE SHELF',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.inter(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      'Discover your next read',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.playfairDisplay(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: DSColors.charcoal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              InkWell(
                onTap: widget.onExplorePressed,
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 3,
                  ),
                  child: Text(
                    'See all →',
                    style: GoogleFonts.inter(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: DSColors.deepForestGreen,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Clothbound hardcover editions inspired by PageStory aesthetic
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (int i = 0; i < tileCount; i++) ...[
                Expanded(
                  child: AnimatedBuilder(
                    animation: _floatAnimation,
                    builder: (context, child) {
                      final phase = i == 1 ? -1.0 : 1.0;
                      final dy = reduceMotion
                          ? 0.0
                          : phase * 2.0 * (_floatAnimation.value - 0.5);
                      return Transform.translate(
                        offset: Offset(0, dy),
                        child: child,
                      );
                    },
                    child: buildClothTile(i),
                  ),
                ),
                if (i < tileCount - 1) const SizedBox(width: 8),
              ],
            ],
          ),
        ],
      ),
    );

    if (isDesktop) {
      return spotlightCard;
    }

    // Mobile & Tablet: warm framed library photo + clothbound shelf card
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            const HeroEditorialImage(),
            Positioned(
              left: 12,
              bottom: 12,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: DSColors.paperWhite.withValues(alpha: 0.94),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: DSColors.antiqueGold.withValues(alpha: 0.5),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.auto_awesome_rounded,
                      size: 13,
                      color: DSColors.antiqueGold,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      'Curated Print Marketplace',
                      style: GoogleFonts.inter(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: DSColors.deepForestGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        spotlightCard,
      ],
    );
  }
}

class _HeroInlineTrustItem extends StatelessWidget {
  final dynamic icon;
  final String label;

  const _HeroInlineTrustItem({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        icon is IconData
            ? Icon(icon as IconData, size: 13, color: DSColors.antiqueGold)
            : FaIcon(icon, size: 12, color: DSColors.antiqueGold),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: DSColors.charcoal.withValues(alpha: 0.72),
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickCategoryPill extends StatefulWidget {
  final String label;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _QuickCategoryPill({
    required this.label,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_QuickCategoryPill> createState() => _QuickCategoryPillState();
}

class _QuickCategoryPillState extends State<_QuickCategoryPill> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(999),
        child: AnimatedContainer(
          duration: Duration(milliseconds: widget.reduceMotion ? 0 : 180),
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
          decoration: BoxDecoration(
            color: _hovered ? DSColors.softMint : DSColors.paperWhite,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(
              color: _hovered ? DSColors.deepForestGreen : DSColors.softBorder,
            ),
          ),
          child: Text(
            widget.label,
            style: GoogleFonts.inter(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: _hovered ? DSColors.deepForestGreen : DSColors.charcoal,
            ),
          ),
        ),
      ),
    );
  }
}

class _EntranceMotion extends StatelessWidget {
  final Widget child;
  final bool reduceMotion;
  final double offsetY;
  final int durationMs;

  const _EntranceMotion({
    required this.child,
    required this.reduceMotion,
    required this.offsetY,
    required this.durationMs,
  });

  @override
  Widget build(BuildContext context) {
    if (reduceMotion) return child;
    return TweenAnimationBuilder<double>(
      duration: Duration(milliseconds: durationMs),
      curve: Curves.easeOutCubic,
      tween: Tween<double>(begin: 0.0, end: 1.0),
      builder: (context, value, targetChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, offsetY * (1 - value)),
            child: targetChild,
          ),
        );
      },
      child: child,
    );
  }
}

class _HeroBookPreviewTile extends StatefulWidget {
  final String title;
  final String author;
  final String coverUrl;
  final String tag;
  final String priceLabel;
  final int variantIndex;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _HeroBookPreviewTile({
    required this.title,
    required this.author,
    required this.coverUrl,
    required this.tag,
    required this.priceLabel,
    this.variantIndex = 0,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_HeroBookPreviewTile> createState() => _HeroBookPreviewTileState();
}

class _HeroBookPreviewTileState extends State<_HeroBookPreviewTile> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    // Editorial clothbound palette inspired by PageStory hardcover editions
    const bgColors = [
      DSColors.deepForestGreen,
      Color(0xFFEBE2D1),
      Color(0xFF283A33),
    ];
    const textColors = [
      Color(0xFFF9F4E8),
      DSColors.deepForestGreen,
      Color(0xFFF3ECE0),
    ];
    const borderColors = [
      DSColors.antiqueGold,
      DSColors.deepForestGreen,
      DSColors.antiqueGold,
    ];

    final bg = bgColors[widget.variantIndex % bgColors.length];
    final fg = textColors[widget.variantIndex % textColors.length];
    final accent = borderColors[widget.variantIndex % borderColors.length];

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: InkWell(
        onTap: widget.onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration: Duration(milliseconds: widget.reduceMotion ? 0 : 180),
          curve: Curves.easeOutCubic,
          transform: !widget.reduceMotion && _hovered
              ? Matrix4.translationValues(0, -4, 0)
              : Matrix4.identity(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 3 / 4,
                child: Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: bg,
                    borderRadius: BorderRadius.circular(8),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.14),
                        blurRadius: 8,
                        offset: const Offset(2, 4),
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(5),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(
                        color: accent.withValues(alpha: 0.55),
                        width: 0.8,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            widget.tag.toUpperCase(),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.inter(
                              fontSize: 7.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: fg,
                            ),
                          ),
                        ),
                        Text(
                          widget.title,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 10.5,
                            height: 1.15,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        Text(
                          widget.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 8,
                            color: fg.withValues(alpha: 0.78),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                widget.priceLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: DSColors.deepForestGreen,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Editorial bookshop showcase image displayed inside [HomeHeroSection]
/// on both Android and Web using a locally bundled asset with responsive
/// cropping and a forest-green editorial fallback.
class HeroEditorialImage extends StatelessWidget {
  final String assetPath;
  final bool fullBleed;
  final Alignment alignment;

  const HeroEditorialImage({
    super.key,
    this.assetPath = 'assets/images/hero.png',
    this.fullBleed = false,
    this.alignment = const Alignment(0, 0.15),
  });

  @override
  Widget build(BuildContext context) {
    final content = Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: DSColors.deepForestGreen,
        borderRadius: fullBleed ? BorderRadius.zero : BorderRadius.circular(14),
        border: fullBleed
            ? null
            : Border.all(color: DSColors.softBorder, width: 1),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset(
            assetPath,
            fit: BoxFit.cover,
            alignment: alignment,
            errorBuilder: (context, error, stackTrace) => _buildFallback(),
          ),
          if (!fullBleed)
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      DSColors.deepForestGreen.withValues(alpha: 0.24),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );

    if (fullBleed) {
      return content;
    }

    return AspectRatio(aspectRatio: 16 / 9, child: content);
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
