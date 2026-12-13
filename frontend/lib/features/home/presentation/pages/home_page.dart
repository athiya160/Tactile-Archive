import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:libri_flow/features/home/presentation/bloc/home_bloc.dart';
import 'package:libri_flow/features/home/domain/entities/book.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/design_system/design_system.dart';
import 'package:libri_flow/core/widgets/login_required_dialog.dart';

import 'package:libri_flow/features/home/presentation/widgets/home_hero_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_benefits_bar.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_persona_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_animated_category_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_book_carousel.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_transaction_modes_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_features_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_exchange_hubs_preview.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_steps_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_why_choose_us_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_sell_cta_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_footer.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _catalogSectionKey = GlobalKey();
  String? _lastLoadedPersona;
  late bool _lastLoggedIn;

  @override
  void initState() {
    super.initState();
    _lastLoggedIn = ApiService.isLoggedIn;
    _lastLoadedPersona = ApiService.effectiveDiscoveryPersona;
    ApiService.authState.addListener(_onSessionOrPersonaChanged);
    ApiService.experienceState.addListener(_onSessionOrPersonaChanged);
    context.read<HomeBloc>().add(HomeStarted(persona: _lastLoadedPersona));
  }

  void _onSessionOrPersonaChanged() {
    if (!mounted) return;
    final nextLoggedIn = ApiService.isLoggedIn;
    final nextPersona = ApiService.effectiveDiscoveryPersona;
    if (nextLoggedIn != _lastLoggedIn || nextPersona != _lastLoadedPersona) {
      _lastLoggedIn = nextLoggedIn;
      _lastLoadedPersona = nextPersona;
      context.read<HomeBloc>().add(HomeStarted(persona: nextPersona));
    }
  }

  @override
  void dispose() {
    ApiService.authState.removeListener(_onSessionOrPersonaChanged);
    ApiService.experienceState.removeListener(_onSessionOrPersonaChanged);
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateToBrowse() {
    context.go('/browse?scope=all');
  }

  void _scrollToCatalog() {
    final targetContext = _catalogSectionKey.currentContext;
    if (targetContext != null) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    } else {
      _navigateToBrowse();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: DSColors.warmIvory,
      body: BlocBuilder<HomeBloc, HomeState>(
        builder: (context, state) {
          return _buildBody(context, state);
        },
      ),
    );
  }

  Widget _buildBody(BuildContext context, HomeState state) {
    if (state is HomeInitial ||
        (state is HomeLoading && state is! HomeLoaded)) {
      return const DSLoadingWidget();
    }

    if (state is HomeError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 460),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: DSColors.paperWhite,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: DSColors.softBorder),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.menu_book_outlined,
                  size: 42,
                  color: DSColors.mutedTerracotta,
                ),
                const SizedBox(height: 12),
                Text(
                  'Unable to Load Marketplace',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  state.message,
                  textAlign: TextAlign.center,
                  style: Theme.of(
                    context,
                  ).textTheme.bodyMedium?.copyWith(color: DSColors.error),
                ),
                const SizedBox(height: 18),
                ElevatedButton.icon(
                  onPressed: () => context.read<HomeBloc>().add(
                    HomeStarted(persona: ApiService.effectiveDiscoveryPersona),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                  ),
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (state is HomeLoaded) {
      return RefreshIndicator(
        color: DSColors.primary,
        onRefresh: () async {
          context.read<HomeBloc>().add(
            HomeStarted(persona: ApiService.effectiveDiscoveryPersona),
          );
        },
        child: _buildHomeContent(context, state),
      );
    }

    return const SizedBox.shrink();
  }

  List<Book> _combineUniqueBooks(List<Book> primary, List<Book> secondary) {
    final seen = <String>{};
    final result = <Book>[];
    for (final book in [...primary, ...secondary]) {
      if (seen.add(book.id)) {
        result.add(book);
      }
    }
    return result;
  }

  Widget _buildHomeContent(BuildContext context, HomeLoaded state) {
    final featuredBooks = state.featuredBooks;
    final catalogBooks = state.catalogBooks;
    final combinedBooks = _combineUniqueBooks(featuredBooks, catalogBooks);

    // Real popularity filter: only include books backed by actual ratings or reviews
    final popularBooks =
        combinedBooks
            .where(
              (b) => (b.totalReviews > 0 && b.rating > 0) || b.rating >= 4.7,
            )
            .toList()
          ..sort((a, b) {
            final scoreB = (b.totalReviews * 20) + (b.rating * 10);
            final scoreA = (a.totalReviews * 20) + (a.rating * 10);
            return scoreB.compareTo(scoreA);
          });

    final newArrivals = state.newArrivals.isNotEmpty
        ? state.newArrivals
        : (List<Book>.from(catalogBooks)..sort((a, b) {
            if (a.createdAt != null && b.createdAt != null) {
              return b.createdAt!.compareTo(a.createdAt!);
            }
            return 0;
          }));

    final isCatalogEmpty =
        featuredBooks.isEmpty && catalogBooks.isEmpty && newArrivals.isEmpty;

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. EDITORIAL HERO SECTION (Warm Ivory + Search + Book Showcase + Actions)
          HomeHeroSection(
            showcaseBooks: featuredBooks.isNotEmpty
                ? featuredBooks
                : catalogBooks,
            onExplorePressed: _navigateToBrowse,
            onExploreCatalogPressed: _scrollToCatalog,
            onSellPressed: () {
              if (ApiService.isLoggedIn) {
                if (ApiService.isProvider) {
                  context.go('/sell');
                } else {
                  context.go('/profile');
                }
              } else {
                LoginRequiredDialog.show(context);
              }
            },
          ),

          // 2. TRUST BENEFITS STRIP
          const HomeBenefitsBar(),

          // 3. PERSONA-AWARE INTRODUCTION / RECOMMENDATIONS / PROVIDER STOREFRONT
          HomePersonaSection(
            catalogBooks: catalogBooks,
            featuredBooks: featuredBooks,
          ),

          // Visitor role pathways (shown when signed out for clear onboarding)
          ValueListenableBuilder<bool>(
            valueListenable: ApiService.authState,
            builder: (context, isLoggedIn, _) {
              if (isLoggedIn) return const SizedBox.shrink();
              return const HomeRolesEntrySection();
            },
          ),

          // 4. CATEGORY DISCOVERY (6 real mapped categories)
          HomeAnimatedCategorySection(
            availableCategories: state.categories,
            catalogBooks: combinedBooks,
            onCategorySelected: (category) {
              context.read<HomeBloc>().add(HomeCategorySelected(category));
              context.go('/browse?category=${Uri.encodeComponent(category)}');
            },
          ),

          if (isCatalogEmpty)
            _buildEmptyCatalogCard(context)
          else ...[
            // 5. FEATURED BOOKS (Renders already-fetched featuredBooks)
            if (featuredBooks.isNotEmpty)
              Container(
                key: _catalogSectionKey,
                child: HomeBookCarousel(
                  eyebrow: 'FEATURED COLLECTION',
                  title: 'Featured Books',
                  subtitle:
                      'Standout print editions curated from The Tactile Archive marketplace.',
                  books: featuredBooks,
                  viewAllRoute: '/browse?scope=all',
                ),
              ),

            // 6. POPULAR BOOKS (Rendered ONLY when real rating/review popularity data exists)
            if (popularBooks.isNotEmpty)
              HomeBookCarousel(
                eyebrow: 'COMMUNITY FAVORITES',
                title: 'Popular Books',
                subtitle:
                    'Highly rated titles backed by verified reader ratings and reviews.',
                books: popularBooks.take(10).toList(),
                viewAllRoute: '/browse?scope=all',
              ),

            // 7. NEW ARRIVALS
            if (newArrivals.isNotEmpty)
              Container(
                key: featuredBooks.isEmpty ? _catalogSectionKey : null,
                child: HomeBookCarousel(
                  eyebrow: 'FRESHLY LISTED',
                  title: 'New Arrivals',
                  subtitle:
                      'Newly added physical copies available across our community shelves.',
                  books: newArrivals.take(10).toList(),
                  viewAllRoute: '/browse?scope=all',
                ),
              ),

            // 8. INTERACTIVE BUY, RENT & BORROW DISCOVERY
            HomeTransactionModesSection(books: combinedBooks),
          ],

          // 9. DEDICATED PLATFORM FEATURES (Renting, AI Discovery, Condition Inspection)
          const HomeFeaturesSection(),

          // 10. VERIFIED EXCHANGE HUBS
          const HomeExchangeHubsPreview(),

          // 11. HOW IT WORKS
          const HomeStepsSection(),

          // 12. TRUST & SAFETY BENEFITS + SUSTAINABILITY
          const HomeWhyChooseUsSection(),
          _buildSustainabilitySection(context),

          // 13. PROVIDER / SELLER CTA
          const HomeSellCtaSection(),

          // 14. THE TACTILE ARCHIVE FOOTER
          const HomeFooter(),

          // 15. BOTTOM CLEARANCE FOR MOBILE NAVBAR & FLOATING CHATBOT
          SizedBox(height: MediaQuery.of(context).padding.bottom + 85),
        ],
      ),
    );
  }

  Widget _buildEmptyCatalogCard(BuildContext context) {
    return Container(
      key: _catalogSectionKey,
      padding: const EdgeInsets.symmetric(vertical: 32, horizontal: 20),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 680),
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: DSColors.paperWhite,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: DSColors.softBorder),
          ),
          child: Column(
            children: [
              const Icon(
                Icons.auto_stories_outlined,
                size: 42,
                color: DSColors.deepForestGreen,
              ),
              const SizedBox(height: 12),
              Text(
                'No Books Currently Listed',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: DSColors.deepForestGreen,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Refresh the catalog or explore verified community hubs while new editions are approved.',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                  fontSize: 13.5,
                  color: DSColors.textLight,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton.icon(
                    onPressed: () => context.read<HomeBloc>().add(
                      HomeStarted(
                        persona: ApiService.effectiveDiscoveryPersona,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: DSColors.deepForestGreen,
                      foregroundColor: Colors.white,
                    ),
                    icon: const Icon(Icons.refresh_rounded, size: 16),
                    label: const Text('Refresh Catalog'),
                  ),
                  OutlinedButton(
                    onPressed: _navigateToBrowse,
                    child: const Text('Browse Archive'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSustainabilitySection(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isDesktop = screenWidth >= 800;

    final impacts = [
      {
        'icon': Icons.recycling,
        'title': 'Circular Campus Economy',
        'desc':
            'Textbooks pass from semester to semester rather than gathering dust on shelves.',
        'color': DSColors.deepForestGreen,
      },
      {
        'icon': Icons.auto_stories,
        'title': 'Preserving Print Heritage',
        'desc':
            'Beloved editions, literature, and study volumes reach new readers with every handoff.',
        'color': DSColors.mutedTerracotta,
      },
      {
        'icon': Icons.location_on,
        'title': 'Neighborhood Hubs',
        'desc':
            'Local exchange points and smart lockers reduce packaging waste and transit distance.',
        'color': DSColors.secondaryGreen,
      },
    ];

    return Container(
      padding: EdgeInsets.symmetric(
        vertical: isDesktop ? 36 : 24,
        horizontal: isDesktop ? 32 : 16,
      ),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1200),
          padding: EdgeInsets.all(isDesktop ? 36 : 22),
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
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 2,
                    color: DSColors.mutedTerracotta,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      'CIRCULAR READING ECOSYSTEM',
                      style: GoogleFonts.inter(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 1.2,
                        color: DSColors.mutedTerracotta,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'A Sustainable Second Life For Every Book',
                style: GoogleFonts.playfairDisplay(
                  fontSize: isDesktop ? 26 : 20,
                  fontWeight: FontWeight.w700,
                  color: DSColors.deepForestGreen,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'The Tactile Archive keeps physical books and academic textbooks circulating across local communities and campuses.',
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: DSColors.textMuted,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              if (isDesktop)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: impacts.map((item) {
                    return Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: _buildImpactCard(item),
                      ),
                    );
                  }).toList(),
                )
              else
                Column(
                  children: impacts.map((item) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _buildImpactCard(item),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImpactCard(Map<String, dynamic> item) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: DSColors.warmIvory,
        borderRadius: BorderRadius.circular(DSRadius.card),
        border: Border.all(color: DSColors.softBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (item['color'] as Color).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Icon(
                item['icon'] as IconData,
                size: 18,
                color: item['color'] as Color,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            item['title'] as String,
            style: GoogleFonts.playfairDisplay(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: DSColors.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item['desc'] as String,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              color: DSColors.textLight,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
