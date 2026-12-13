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
      'color': const Color(0xFFE8F5E9),
      'accent': DSColors.deepForestGreen,
    },
    {
      'name': 'Fiction',
      'aliases': ['fiction'],
      'subtitle': 'Contemporary, Literary & Sci-Fi',
      'icon': FontAwesomeIcons.bookOpen,
      'color': const Color(0xFFE0F2F1),
      'accent': const Color(0xFF00695C),
    },
    {
      'name': 'Romance',
      'aliases': ['romance', 'romance & drama'],
      'subtitle': 'Contemporary & Classic Love',
      'icon': FontAwesomeIcons.heart,
      'color': const Color(0xFFFCE4EC),
      'accent': const Color(0xFFBE185D),
    },
    {
      'name': 'Computer Science',
      'aliases': ['computer science', 'tech & programming', 'technology'],
      'subtitle': 'Systems, AI & Software Craft',
      'icon': FontAwesomeIcons.laptopCode,
      'color': const Color(0xFFE8EAF6),
      'accent': const Color(0xFF283593),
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
      'color': const Color(0xFFFFF3E0),
      'accent': const Color(0xFFB7791F),
    },
    {
      'name': 'Rare Finds',
      'aliases': ['rare finds', 'rare finds & collectibles', 'rare books'],
      'subtitle': 'First Editions & Collectibles',
      'icon': FontAwesomeIcons.gem,
      'color': const Color(0xFFFFF8E1),
      'accent': const Color(0xFF925E0C),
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
    return Container(
      width: double.infinity,
      color: const Color(0xFFFDFBF7),
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
      alignment: Alignment.center,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1400),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // SECTION HEADER WITH SLIDE & FADE ANIMATION
            TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 600),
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
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final isNarrow = constraints.maxWidth < 650;
                  final titleCol = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE6F4EE),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'EXPLORE MARKETPLACE',
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0D3B2E),
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Browse by Category',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: isNarrow ? 22 : 32,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF252923),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Find textbooks, fiction, research volumes, and rare editions',
                        style: GoogleFonts.inter(
                          fontSize: isNarrow ? 12 : 14,
                          color: const Color(0xFF718096),
                        ),
                      ),
                    ],
                  );

                  final viewAllBtn = InkWell(
                    onTap: () => context.go('/browse'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'View all categories',
                            style: GoogleFonts.inter(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0D3B2E),
                            ),
                          ),
                          const SizedBox(width: 6),
                          const Icon(
                            Icons.arrow_forward,
                            size: 16,
                            color: Color(0xFF0D3B2E),
                          ),
                        ],
                      ),
                    ),
                  );

                  if (isNarrow) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        titleCol,
                        const SizedBox(height: 12),
                        viewAllBtn,
                      ],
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
              ),
            ),
            const SizedBox(height: 24),

            // ANIMATED CATEGORY CARDS GRID
            LayoutBuilder(
              builder: (context, constraints) {
                final displayCategories = _resolveDisplayCategories();
                final isMobile = constraints.maxWidth < 640;
                final crossCount = constraints.maxWidth >= 1024
                    ? 3
                    : (constraints.maxWidth >= 640 ? 2 : 2);

                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: crossCount,
                    childAspectRatio: constraints.maxWidth >= 1024
                        ? 2.4
                        : (isMobile ? 2.0 : 2.2),
                    crossAxisSpacing: isMobile ? 10 : 16,
                    mainAxisSpacing: isMobile ? 10 : 16,
                  ),
                  itemCount: displayCategories.length,
                  itemBuilder: (context, index) {
                    final cat = displayCategories[index];

                    // STAGGERED FADE & SLIDE ANIMATION PER CARD
                    return TweenAnimationBuilder<double>(
                      duration: Duration(milliseconds: 500 + (index * 100)),
                      tween: Tween<double>(begin: 0.0, end: 1.0),
                      builder: (context, value, child) {
                        return Opacity(
                          opacity: value,
                          child: Transform.translate(
                            offset: Offset(0, 30 * (1 - value)),
                            child: child,
                          ),
                        );
                      },
                      child: _CategoryAnimatedCard(
                        category: cat,
                        onTap: () =>
                            widget.onCategorySelected(cat['name'] as String),
                      ),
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
  final VoidCallback onTap;

  const _CategoryAnimatedCard({required this.category, required this.onTap});

  @override
  State<_CategoryAnimatedCard> createState() => _CategoryAnimatedCardState();
}

class _CategoryAnimatedCardState extends State<_CategoryAnimatedCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 640;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedScale(
          scale: _isHovered ? 1.03 : 1.0,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.symmetric(
              horizontal: isMobile ? 10 : 18,
              vertical: isMobile ? 10 : 16,
            ),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: _isHovered
                    ? (widget.category['accent'] as Color).withValues(
                        alpha: 0.5,
                      )
                    : const Color(0xFFEDF2F7),
                width: _isHovered ? 1.5 : 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: _isHovered
                      ? (widget.category['accent'] as Color).withValues(
                          alpha: 0.12,
                        )
                      : Colors.black.withValues(alpha: 0.02),
                  blurRadius: _isHovered ? 16 : 8,
                  offset: Offset(0, _isHovered ? 8 : 2),
                ),
              ],
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: isMobile ? 36 : 48,
                  height: isMobile ? 36 : 48,
                  decoration: BoxDecoration(
                    color: widget.category['color'] as Color,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: FaIcon(
                      widget.category['icon'] as dynamic,
                      size: isMobile ? 15 : 20,
                      color: widget.category['accent'] as Color,
                    ),
                  ),
                ),
                SizedBox(width: isMobile ? 8 : 14),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.category['name'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 12.5 : 15,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF252923),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        widget.category['subtitle'] as String,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: isMobile ? 10 : 12,
                          color: const Color(0xFF77786F),
                        ),
                      ),
                    ],
                  ),
                ),
                if (!isMobile)
                  AnimatedOpacity(
                    duration: const Duration(milliseconds: 200),
                    opacity: _isHovered ? 1.0 : 0.4,
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 14,
                      color: widget.category['accent'] as Color,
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
