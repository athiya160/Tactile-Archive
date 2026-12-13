import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/design_system/tokens/ds_colors.dart';
import '../../../../core/design_system/components/ds_indicators.dart';
import '../../../../core/services/api_service.dart';
import '../bloc/home_bloc.dart';
import '../../domain/entities/book.dart';
import '../../../../core/widgets/tactile_footer.dart';

/// Customer Dashboard & Marketplace Experience.
///
/// Designed specifically for general customers who want to browse, search,
/// buy new & pre-owned books, rent, or request community borrowing without
/// forced academic study plans or reader-specific constraints.
class CustomerDashboardPage extends StatefulWidget {
  const CustomerDashboardPage({super.key});

  @override
  State<CustomerDashboardPage> createState() => _CustomerDashboardPageState();
}

class _CustomerDashboardPageState extends State<CustomerDashboardPage> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _selectedCategory = 'All';
  String _activeTab = 'all'; // all, buy, rent, borrow

  List<Map<String, dynamic>> _customerRecommendations = [];
  List<Map<String, dynamic>> _popularBooks = [];
  List<Map<String, dynamic>> _newArrivals = [];

  final List<String> _categories = [
    'All',
    'Fiction',
    'Romance',
    'Classic Literature',
    'Computer Science',
    'Non-Fiction',
    'Philosophy',
    'Poetry',
    'History & Maps',
    'Rare Finds',
    'Academic & Textbooks',
  ];

  @override
  void initState() {
    super.initState();
    context.read<HomeBloc>().add(HomeStarted(persona: 'customer'));
    _loadCustomerDiscoveryHighlights();
  }

  Future<void> _loadCustomerDiscoveryHighlights() async {
    try {
      final recsFuture = ApiService.getPersonalizedRecommendations(
        limit: 8,
        persona: 'customer',
      );
      final popularFuture = ApiService.getBooks(
        page: 1,
        limit: 8,
        sortBy: 'rating',
        persona: 'customer',
      );
      final newestFuture = ApiService.getBooks(
        page: 1,
        limit: 8,
        sortBy: 'newest',
        persona: 'customer',
      );

      final recs = await recsFuture.catchError((_) => <Map<String, dynamic>>[]);
      final popRes = await popularFuture.catchError(
        (_) => <String, dynamic>{'data': []},
      );
      final newRes = await newestFuture.catchError(
        (_) => <String, dynamic>{'data': []},
      );

      if (!mounted) return;
      setState(() {
        _customerRecommendations = recs;
        _popularBooks =
            (popRes['data'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            [];
        _newArrivals =
            (newRes['data'] as List?)
                ?.whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList() ??
            [];
      });
    } catch (_) {}
  }

  bool _matchesCategory(Book book, String selected) {
    if (selected == 'All') return true;
    final sel = selected.toLowerCase();
    final cats = <String>[
      book.category.toLowerCase(),
      ...book.categories.map((c) => c.toLowerCase()),
    ];
    if (cats.any((c) => c == sel || c.contains(sel))) return true;
    if (sel == 'computer science') {
      return cats.any(
        (c) =>
            c.contains('tech') ||
            c.contains('programming') ||
            c.contains('computer'),
      );
    }
    if (sel == 'classic literature') {
      return cats.any((c) => c.contains('classic') || c.contains('literature'));
    }
    if (sel == 'academic & textbooks') {
      return cats.any((c) => c.contains('textbook') || c.contains('academic'));
    }
    return false;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DSColors.warmIvory,
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          if (state is HomeInitial ||
              (state is HomeLoading && state is! HomeLoaded)) {
            return const DSLoadingWidget();
          }

          if (state is HomeError) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: DSColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    state.message,
                    style: GoogleFonts.inter(
                      color: DSColors.error,
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () =>
                        context.read<HomeBloc>().add(HomeStarted()),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DSColors.deepForestGreen,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }

          if (state is HomeLoaded) {
            return RefreshIndicator(
              color: DSColors.deepForestGreen,
              onRefresh: () async {
                context.read<HomeBloc>().add(HomeStarted(persona: 'customer'));
                await _loadCustomerDiscoveryHighlights();
              },
              child: _buildDashboardContent(context, state),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  Widget _buildDashboardContent(BuildContext context, HomeLoaded state) {
    final userName = ApiService.userName ?? 'Book Collector';
    final allBooks = state.catalogBooks;

    // Filter books based on search, category, and Buy/Rent/Borrow tab
    final filteredBooks = allBooks.where((book) {
      final matchesSearch =
          _searchCtrl.text.isEmpty ||
          book.title.toLowerCase().contains(_searchCtrl.text.toLowerCase()) ||
          book.author.toLowerCase().contains(_searchCtrl.text.toLowerCase()) ||
          book.category.toLowerCase().contains(_searchCtrl.text.toLowerCase());
      final matchesCategory = _matchesCategory(book, _selectedCategory);
      final matchesTab =
          _activeTab == 'all' ||
          (_activeTab == 'buy' && book.canBuy) ||
          (_activeTab == 'rent' && book.canRent) ||
          (_activeTab == 'borrow' && book.canBorrow);
      return matchesSearch && matchesCategory && matchesTab;
    }).toList();

    return LayoutBuilder(
      builder: (context, constraints) {
        final isDesktop = constraints.maxWidth >= 900;
        final horizontalPadding = isDesktop ? 48.0 : 16.0;

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // 1. HERO CUSTOMER WELCOME BANNER
              _buildCustomerHero(
                context,
                userName,
                isDesktop,
                horizontalPadding,
              ),

              const SizedBox(height: 24),

              // 2. QUICK ACTIONS ROW
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _buildQuickActionPills(context, isDesktop),
              ),

              const SizedBox(height: 28),

              // 3. SEARCH & FILTER SECTION
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _buildSearchAndFilterBar(isDesktop),
              ),

              const SizedBox(height: 20),

              // 4. CATEGORY SELECTOR CHIPS
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _buildCategoryChips(),
              ),

              const SizedBox(height: 28),

              // 5. MARKETPLACE CATALOG GRID
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _getSectionHeading(),
                              style: GoogleFonts.playfairDisplay(
                                fontSize: isDesktop ? 26 : 20,
                                fontWeight: FontWeight.bold,
                                color: DSColors.deepForestGreen,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Showing ${filteredBooks.length} verified listings available for immediate delivery',
                              style: GoogleFonts.inter(
                                fontSize: 12.5,
                                color: DSColors.textMuted,
                              ),
                            ),
                          ],
                        ),
                        if (filteredBooks.isNotEmpty)
                          TextButton.icon(
                            onPressed: () => context.go('/browse?scope=all'),
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                            ),
                            label: Text(
                              'Explore All',
                              style: GoogleFonts.inter(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                            style: TextButton.styleFrom(
                              foregroundColor: DSColors.deepForestGreen,
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    if (filteredBooks.isEmpty)
                      _buildEmptyState()
                    else
                      _buildBooksGrid(filteredBooks, isDesktop),
                  ],
                ),
              ),

              if (_customerRecommendations.isNotEmpty) ...[
                const SizedBox(height: 32),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: _buildHighlightCarousel(
                    context,
                    title: 'Recommended For You',
                    subtitle:
                        'Curated general-reading picks across Fiction, Classics, Romance, and Tech',
                    books: _customerRecommendations,
                  ),
                ),
              ],

              if (_popularBooks.isNotEmpty) ...[
                const SizedBox(height: 28),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: _buildHighlightCarousel(
                    context,
                    title: 'Popular Books',
                    subtitle: 'Highest-rated approved community listings',
                    books: _popularBooks,
                  ),
                ),
              ],

              if (_newArrivals.isNotEmpty) ...[
                const SizedBox(height: 28),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                  child: _buildHighlightCarousel(
                    context,
                    title: 'New Arrivals',
                    subtitle:
                        'Recently approved additions to The Tactile Archive',
                    books: _newArrivals,
                  ),
                ),
              ],

              const SizedBox(height: 48),

              // 6. CUSTOMER PERKS & GUARANTEES
              Padding(
                padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
                child: _buildTrustGuarantees(isDesktop),
              ),

              const SizedBox(height: 48),

              // 7. FOOTER
              const TactileFooter(),
            ],
          ),
        );
      },
    );
  }

  String _getSectionHeading() {
    switch (_activeTab) {
      case 'buy':
        return 'Books to Purchase';
      case 'rent':
        return 'Affordable Rental Collection';
      case 'borrow':
        return 'Free Community Borrowing Hub';
      default:
        return 'Explore Book Marketplace';
    }
  }

  Widget _buildCustomerHero(
    BuildContext context,
    String userName,
    bool isDesktop,
    double padding,
  ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: padding,
        vertical: isDesktop ? 36 : 24,
      ),
      decoration: BoxDecoration(
        color: DSColors.deepForestGreen,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.15),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFD4AF37).withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFFD4AF37).withValues(alpha: 0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.verified,
                          size: 13,
                          color: Color(0xFFD4AF37),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          'CUSTOMER MARKETPLACE',
                          style: GoogleFonts.inter(
                            fontSize: 10.5,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.8,
                            color: const Color(0xFFFDE68A),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '🛡️ 100% Escrow Protection',
                      style: GoogleFonts.inter(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
              IconButton(
                tooltip: 'My Account Settings',
                onPressed: () => context.go('/account-settings'),
                icon: const Icon(
                  Icons.settings_outlined,
                  color: Colors.white70,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Welcome back, $userName',
            style: GoogleFonts.playfairDisplay(
              fontSize: isDesktop ? 34 : 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Discover rare, new, and pre-owned books from trusted community readers. Buy, rent with zero deposit, or borrow locally.',
            style: GoogleFonts.inter(
              fontSize: isDesktop ? 14 : 12.5,
              color: Colors.white.withValues(alpha: 0.85),
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionPills(BuildContext context, bool isDesktop) {
    final actions = [
      {
        'label': 'Cart',
        'icon': Icons.shopping_bag_outlined,
        'path': '/cart',
        'badge': null,
      },
      {
        'label': 'My Orders',
        'icon': Icons.receipt_long_outlined,
        'path': '/order-history',
        'badge': null,
      },
      {
        'label': 'Living Bookshelf',
        'icon': Icons.auto_stories_outlined,
        'path': '/library',
        'badge': null,
      },
      {
        'label': 'Saved Wishlist',
        'icon': Icons.favorite_border,
        'path': '/favorites',
        'badge': null,
      },
      {
        'label': 'Exchange Hubs',
        'icon': Icons.map_outlined,
        'path': '/exchange-map',
        'badge': '₹0 SWAPS',
      },
      {
        'label': ApiService.isProvider ? 'Manage Store' : 'Become a Provider',
        'icon': Icons.storefront_outlined,
        'path': ApiService.isProvider ? '/provider' : '/profile',
        'badge': ApiService.isProvider ? 'STORE' : 'EARN',
      },
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: actions.map((act) {
          final badge = act['badge'] as String?;
          return Padding(
            padding: const EdgeInsets.only(right: 12),
            child: InkWell(
              onTap: () => context.go(act['path'] as String),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: DSColors.softBorder),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.03),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      act['icon'] as IconData,
                      size: 18,
                      color: DSColors.deepForestGreen,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      act['label'] as String,
                      style: GoogleFonts.inter(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: DSColors.charcoal,
                      ),
                    ),
                    if (badge != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(
                            0xFFD4AF37,
                          ).withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          badge,
                          style: GoogleFonts.inter(
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF975A16),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSearchAndFilterBar(bool isDesktop) {
    return Container(
      padding: const EdgeInsets.all(6),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: DSColors.softBorder),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          // Search Input Field
          Row(
            children: [
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.search, color: Color(0xFF718096), size: 22),
              ),
              Expanded(
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search titles, authors, genres, or ISBN...',
                    hintStyle: GoogleFonts.inter(
                      fontSize: 13,
                      color: const Color(0xFFA0AEC0),
                    ),
                    border: InputBorder.none,
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              if (_searchCtrl.text.isNotEmpty)
                IconButton(
                  icon: const Icon(
                    Icons.clear,
                    size: 18,
                    color: Color(0xFF718096),
                  ),
                  onPressed: () => setState(() => _searchCtrl.clear()),
                ),
            ],
          ),
          const Divider(height: 1, indent: 12, endIndent: 12),
          // Type Pills: All, Buy, Rent, Borrow
          Padding(
            padding: const EdgeInsets.all(6),
            child: Row(
              children: [
                _buildTabPill('all', 'All Books', Icons.auto_awesome),
                const SizedBox(width: 6),
                _buildTabPill(
                  'buy',
                  'Buy New & Used',
                  Icons.shopping_bag_outlined,
                ),
                const SizedBox(width: 6),
                _buildTabPill('rent', 'Rent Books', Icons.access_time_outlined),
                const SizedBox(width: 6),
                _buildTabPill(
                  'borrow',
                  'Borrow Free',
                  Icons.volunteer_activism_outlined,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabPill(String id, String label, IconData icon) {
    final isSelected = _activeTab == id;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _activeTab = id),
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? DSColors.deepForestGreen : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 14,
                color: isSelected ? Colors.white : DSColors.textMuted,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                    color: isSelected ? Colors.white : DSColors.charcoal,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCategoryChips() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _categories.map((cat) {
          final isSelected = _selectedCategory == cat;
          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => setState(() => _selectedCategory = cat),
              backgroundColor: Colors.white,
              selectedColor: DSColors.deepForestGreen.withValues(alpha: 0.12),
              labelStyle: GoogleFonts.inter(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected
                    ? DSColors.deepForestGreen
                    : DSColors.charcoal,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: isSelected
                      ? DSColors.deepForestGreen
                      : DSColors.softBorder,
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildBooksGrid(List<Book> books, bool isDesktop) {
    final crossAxisCount = isDesktop ? 4 : 2;

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: books.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: isDesktop ? 0.62 : 0.58,
      ),
      itemBuilder: (context, index) {
        final book = books[index];
        return _buildBookCard(context, book);
      },
    );
  }

  Widget _buildBookCard(BuildContext context, Book book) {
    return InkWell(
      onTap: () => context.push('/book/${book.id}'),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DSColors.softBorder),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cover Image with badges
            Expanded(
              flex: 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(15),
                    ),
                    child: Image.network(
                      book.coverUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: const Color(0xFFF1F5F9),
                        child: const Center(
                          child: Icon(
                            Icons.book_rounded,
                            color: Color(0xFFCBD5E1),
                            size: 40,
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (book.canRent)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF1E3A2F),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Rent ₹${(book.price > 0 ? (book.price * 0.15).toInt() : 49)}/mo',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  if (book.canBorrow)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFD4AF37),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'Free Borrow',
                          style: GoogleFonts.inter(
                            fontSize: 9.5,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E3A2F),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Details
            Expanded(
              flex: 4,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          book.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.playfairDisplay(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: DSColors.charcoal,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          book.author,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.inter(
                            fontSize: 11,
                            color: DSColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '₹${book.price.toInt()}',
                          style: GoogleFonts.inter(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: DSColors.deepForestGreen,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: DSColors.deepForestGreen.withValues(
                              alpha: 0.08,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: DSColors.deepForestGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHighlightCarousel(
    BuildContext context, {
    required String title,
    required String subtitle,
    required List<Map<String, dynamic>> books,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.playfairDisplay(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: DSColors.deepForestGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      color: DSColors.textMuted,
                    ),
                  ),
                ],
              ),
            ),
            TextButton(
              onPressed: () => context.go('/browse?scope=all'),
              child: Text(
                'Explore All',
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: DSColors.deepForestGreen,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 235,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.take(8).length,
            separatorBuilder: (_, __) => const SizedBox(width: 14),
            itemBuilder: (ctx, i) {
              final b = books[i];
              final id = b['id']?.toString() ?? '';
              final cover = ApiService.resolveImageUrl(
                (b['cover_url'] ??
                        b['image_url'] ??
                        b['coverUrl'] ??
                        b['image'] ??
                        '')
                    .toString(),
              );
              final price =
                  double.tryParse(b['price']?.toString() ?? '0') ?? 0.0;
              final actionLabel = b['can_borrow'] == true
                  ? 'Borrow'
                  : (b['can_rent'] == true ? 'Rent' : 'Buy');

              return InkWell(
                onTap: id.isNotEmpty ? () => context.push('/book/$id') : null,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 165,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: DSColors.softBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Container(
                            width: double.infinity,
                            color: const Color(0xFFF1F5F9),
                            child: cover.isNotEmpty
                                ? Image.network(
                                    cover,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) => const Center(
                                      child: Icon(
                                        Icons.book_rounded,
                                        color: Color(0xFFCBD5E1),
                                        size: 32,
                                      ),
                                    ),
                                  )
                                : const Center(
                                    child: Icon(
                                      Icons.book_rounded,
                                      color: Color(0xFFCBD5E1),
                                      size: 32,
                                    ),
                                  ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        b['title']?.toString() ?? 'Book',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: DSColors.charcoal,
                        ),
                      ),
                      Text(
                        b['author']?.toString() ?? '',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.inter(
                          fontSize: 11,
                          color: DSColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            price > 0 ? '₹${price.toInt()}' : 'Free',
                            style: GoogleFonts.inter(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: DSColors.deepForestGreen,
                            ),
                          ),
                          Text(
                            actionLabel,
                            style: GoogleFonts.inter(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                              color: DSColors.mutedTerracotta,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 40),
        child: Column(
          children: [
            const Icon(
              Icons.search_off_rounded,
              size: 48,
              color: Color(0xFFCBD5E1),
            ),
            const SizedBox(height: 12),
            Text(
              'No books matched your filter',
              style: GoogleFonts.playfairDisplay(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: DSColors.charcoal,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Try adjusting your search terms or clearing selected category filters.',
              style: GoogleFonts.inter(
                fontSize: 12.5,
                color: DSColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() {
                _searchCtrl.clear();
                _selectedCategory = 'All';
                _activeTab = 'all';
              }),
              child: const Text('Reset Filters'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrustGuarantees(bool isDesktop) {
    return Container(
      padding: EdgeInsets.all(isDesktop ? 24 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: DSColors.softBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isNarrow = constraints.maxWidth < 600;
          final items = [
            _buildTrustItem(
              Icons.verified_user_outlined,
              '100% Escrow Protection',
              'Funds held safely until you receive & inspect the book.',
            ),
            _buildTrustItem(
              Icons.handshake_outlined,
              'Zero-Deposit Borrowing',
              'Borrow books from verified community lenders without hefty deposits.',
            ),
            _buildTrustItem(
              Icons.local_shipping_outlined,
              'Fast Local Delivery',
              'Campus exchange lockers & rapid doorstep dispatch in under 48h.',
            ),
            _buildTrustItem(
              Icons.support_agent_outlined,
              '24/7 AI Concierge',
              'Personalized reading assistant & dispute resolution anytime.',
            ),
          ];

          if (isNarrow) {
            return Column(
              children: items
                  .map(
                    (i) => Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: i,
                    ),
                  )
                  .toList(),
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: items
                .map(
                  (i) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: i,
                    ),
                  ),
                )
                .toList(),
          );
        },
      ),
    );
  }

  Widget _buildTrustItem(IconData icon, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: const Color(0xFFB7791F), size: 20),
        ),
        const SizedBox(height: 8),
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: DSColors.deepForestGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 11.5,
            color: DSColors.textMuted,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}
