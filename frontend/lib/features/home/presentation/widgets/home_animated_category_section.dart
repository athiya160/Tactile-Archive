import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/design_system/tokens/ds_colors.dart';
import '../../domain/entities/book.dart';

class HomeAnimatedCategorySection extends StatefulWidget {
  final Function(String) onCategorySelected;
  final List<String> availableCategories;
  final List<Book> catalogBooks;

  const HomeAnimatedCategorySection({
    super.key,
    required this.onCategorySelected,
    this.availableCategories = const [],
    this.catalogBooks = const [],
  });

  @override
  State<HomeAnimatedCategorySection> createState() =>
      _HomeAnimatedCategorySectionState();
}

class _HomeAnimatedCategorySectionState
    extends State<HomeAnimatedCategorySection> {
  static final List<Map<String, dynamic>> _curatedCategories = [
    {
      'name': 'Academic Textbooks',
      'aliases': [
        'academic textbooks',
        'academic & textbooks',
        'textbooks',
        'academic',
      ],
      'subtitle': 'Engineering, Medical & Degree',
      'icon': FontAwesomeIcons.graduationCap,
      'color': DSColors.softMint,
      'accent': DSColors.deepForestGreen,
      'image': 'assets/images/categories/textbooks.jpg',
    },
    {
      'name': 'Fiction',
      'aliases': ['fiction'],
      'subtitle': 'Contemporary, Literary & Sci-Fi',
      'icon': FontAwesomeIcons.bookOpen,
      'color': const Color(0xFFE0F2F1),
      'accent': const Color(0xFF00695C),
      'image': 'assets/images/categories/fiction.jpg',
    },
    {
      'name': 'Romance',
      'aliases': ['romance', 'romance & drama'],
      'subtitle': 'Contemporary & Classic Love',
      'icon': FontAwesomeIcons.heart,
      'color': const Color(0xFFFCE4EC),
      'accent': const Color(0xFFBE185D),
      'image': 'assets/images/categories/romance.jpg',
    },
    {
      'name': 'Computer Science',
      'aliases': ['computer science', 'tech & programming', 'technology'],
      'subtitle': 'Systems, AI & Software Craft',
      'icon': FontAwesomeIcons.laptopCode,
      'color': const Color(0xFFE8EAF6),
      'accent': const Color(0xFF283593),
      'image': 'assets/images/categories/technology.jpg',
    },
    {
      'name': 'Classics',
      'aliases': [
        'classics',
        'classic literature',
        'literature & classics',
        'literature',
      ],
      'subtitle': 'Timeless Print & Heritage',
      'icon': FontAwesomeIcons.landmark,
      'color': DSColors.warmGoldLight,
      'accent': const Color(0xFF925E0C),
      'image': 'assets/images/categories/nonfiction.jpg',
    },
    {
      'name': 'Rare Finds',
      'aliases': ['rare finds', 'rare finds & collectibles', 'rare books'],
      'subtitle': 'First Editions & Collectibles',
      'icon': FontAwesomeIcons.gem,
      'color': const Color(0xFFFBE9E7),
      'accent': DSColors.mutedTerracotta,
      'image': 'assets/images/categories/sciencefiction.jpg',
    },
  ];

  List<Map<String, dynamic>> _resolveDisplayCategories() {
    final normalizedAvailable = widget.availableCategories
        .map((c) => c.trim().toLowerCase())
        .where((c) => c.isNotEmpty && c != 'all' && c != 'all books')
        .toSet();

    final list = <Map<String, dynamic>>[];
    for (final spec in _curatedCategories) {
      final aliases = List<String>.from(spec['aliases'] as List);
      final matchingBooksCount = widget.catalogBooks.where((b) {
        final catLower = b.category.trim().toLowerCase();
        final listLower = b.categories.map((e) => e.trim().toLowerCase());
        return aliases.contains(catLower) || listLower.any(aliases.contains);
      }).length;

      final existsInApi =
          normalizedAvailable.isEmpty ||
          normalizedAvailable.any(aliases.contains) ||
          matchingBooksCount > 0;

      if (existsInApi) {
        final copy = Map<String, dynamic>.from(spec);
        if (matchingBooksCount > 0) {
          copy['subtitle'] =
              '$matchingBooksCount ${matchingBooksCount == 1 ? 'listing' : 'listings'} • ${spec['subtitle']}';
        }
        list.add(copy);
      }
    }

    return list.isNotEmpty ? list : _curatedCategories;
  }

  @override
  Widget build(BuildContext context) {
    final reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    final screenWidth = MediaQuery.of(context).size.width;
    final isMobile = screenWidth < 640;

    final headerWidget = LayoutBuilder(
      builder: (context, constraints) {
        final isNarrow = constraints.maxWidth < 650;
        final titleCol = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: DSColors.softMint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                'EXPLORE MARKETPLACE',
                style: GoogleFonts.inter(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: DSColors.deepForestGreen,
                  letterSpacing: 1.0,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Browse by Category',
              style: GoogleFonts.playfairDisplay(
                fontSize: isNarrow ? 22 : 30,
                fontWeight: FontWeight.bold,
                color: DSColors.charcoal,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Curated book collections across textbooks, fiction, computer science, classics & rare finds',
              style: GoogleFonts.inter(
                fontSize: isNarrow ? 12.5 : 14,
                color: DSColors.textLight,
              ),
            ),
          ],
        );

        final viewAllBtn = InkWell(
          onTap: () => context.go('/browse'),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'View all categories',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: DSColors.deepForestGreen,
                ),
              ],
            ),
          ),
        );

        if (isNarrow) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [titleCol, const SizedBox(height: 10), viewAllBtn],
          );
        }

        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(child: titleCol),
            const SizedBox(width: 16),
            viewAllBtn,
          ],
        );
      },
    );

    final displayCategories = _resolveDisplayCategories();

    return Container(
      width: double.infinity,
      color: const Color(0xFFFDFBF7),
      padding: EdgeInsets.symmetric(
        vertical: isMobile ? 28 : 44,
        horizontal: isMobile ? 16 : 32,
      ),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1200),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            reduceMotion
                ? headerWidget
                : TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 500),
                    tween: Tween<double>(begin: 0.0, end: 1.0),
                    builder: (context, value, child) {
                      return Opacity(
                        opacity: value,
                        child: Transform.translate(
                          offset: Offset(0, 16 * (1 - value)),
                          child: child,
                        ),
                      );
                    },
                    child: headerWidget,
                  ),
            const SizedBox(height: 20),

            if (isMobile)
              SizedBox(
                height: 124,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: displayCategories.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 12),
                  itemBuilder: (context, index) {
                    final cat = displayCategories[index];
                    return SizedBox(
                      width: 248,
                      child: _CategoryAnimatedCard(
                        category: cat,
                        reduceMotion: reduceMotion,
                        onTap: () =>
                            widget.onCategorySelected(cat['name'] as String),
                      ),
                    );
                  },
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  final crossCount = constraints.maxWidth >= 980 ? 3 : 2;
                  return GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: crossCount,
                      childAspectRatio: crossCount == 3 ? 2.45 : 2.35,
                      crossAxisSpacing: 16,
                      mainAxisSpacing: 16,
                    ),
                    itemCount: displayCategories.length,
                    itemBuilder: (context, index) {
                      final cat = displayCategories[index];
                      final card = _CategoryAnimatedCard(
                        category: cat,
                        reduceMotion: reduceMotion,
                        onTap: () =>
                            widget.onCategorySelected(cat['name'] as String),
                      );

                      if (reduceMotion) return card;

                      return TweenAnimationBuilder<double>(
                        duration: Duration(milliseconds: 420 + (index * 70)),
                        tween: Tween<double>(begin: 0.0, end: 1.0),
                        builder: (context, value, child) {
                          return Opacity(
                            opacity: value,
                            child: Transform.translate(
                              offset: Offset(0, 20 * (1 - value)),
                              child: child,
                            ),
                          );
                        },
                        child: card,
                      );
                    },
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryAnimatedCard extends StatefulWidget {
  final Map<String, dynamic> category;
  final bool reduceMotion;
  final VoidCallback onTap;

  const _CategoryAnimatedCard({
    required this.category,
    required this.reduceMotion,
    required this.onTap,
  });

  @override
  State<_CategoryAnimatedCard> createState() => _CategoryAnimatedCardState();
}

class _CategoryAnimatedCardState extends State<_CategoryAnimatedCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 640;
    final accent = widget.category['accent'] as Color;
    final imagePath = widget.category['image'] as String?;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: (!widget.reduceMotion && _isHovered) ? 1.02 : 1.0,
          duration: Duration(milliseconds: widget.reduceMotion ? 0 : 180),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: Duration(milliseconds: widget.reduceMotion ? 0 : 180),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 12 : 14,
              vertical: isMobile ? 10 : 12,
            ),
            decoration: BoxDecoration(
              color: DSColors.paperWhite,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: _isHovered
                    ? accent.withValues(alpha: 0.55)
                    : DSColors.softBorder,
                width: _isHovered ? 1.4 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isHovered
                      ? accent.withValues(alpha: 0.12)
                      : DSColors.charcoal.withValues(alpha: 0.03),
                  blurRadius: _isHovered ? 16 : 8,
                  offset: Offset(0, _isHovered ? 6 : 2),
                ),
              ],
            ),
            child: Row(
              children: [
                // Bundled category photography thumbnail with subtle icon badge
                Container(
                  width: isMobile ? 54 : 62,
                  height: isMobile ? 74 : 84,
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: widget.category['color'] as Color,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: DSColors.softBorder),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (imagePath != null)
                        Image.asset(
                          imagePath,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(
                            child: FaIcon(
                              widget.category['icon'] as dynamic,
                              size: 20,
                              color: accent,
                            ),
                          ),
                        ),
                      Positioned(
                        right: 4,
                        bottom: 4,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: DSColors.paperWhite.withValues(alpha: 0.92),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: FaIcon(
                              widget.category['icon'] as dynamic,
                              size: 10,
                              color: accent,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.category['name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isMobile ? 15 : 17,
                          fontWeight: FontWeight.w700,
                          color: DSColors.charcoal,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        widget.category['subtitle'] as String,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 11 : 12,
                          color: DSColors.textLight,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                AnimatedOpacity(
                  duration: Duration(
                    milliseconds: widget.reduceMotion ? 0 : 180,
                  ),
                  opacity: _isHovered ? 1.0 : 0.45,
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    size: 14,
                    color: accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
