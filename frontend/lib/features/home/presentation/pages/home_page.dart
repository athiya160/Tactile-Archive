import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:libri_flow/features/home/presentation/bloc/home_bloc.dart';
import 'package:libri_flow/core/services/api_service.dart';
import 'package:libri_flow/core/design_system/design_system.dart';
import 'package:libri_flow/core/widgets/login_required_dialog.dart';

import 'package:libri_flow/features/home/presentation/widgets/home_hero_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_benefits_bar.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_roles_entry_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_features_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_animated_category_section.dart';
import 'package:libri_flow/features/home/presentation/widgets/home_book_carousel.dart';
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

  @override
  void initState() {
    super.initState();
    context.read<HomeBloc>().add(HomeStarted());
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _navigateToBrowse() {
    context.go('/browse');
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
    if (state is HomeInitial || (state is HomeLoading && state is! HomeLoaded)) {
      return const DSLoadingWidget();
    }

    if (state is HomeError) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.message,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: DSColors.error),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => context.read<HomeBloc>().add(HomeStarted()),
                style: ElevatedButton.styleFrom(
                  backgroundColor: DSColors.deepForestGreen,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (state is HomeLoaded) {
      return RefreshIndicator(
        color: DSColors.primary,
        onRefresh: () async {
          context.read<HomeBloc>().add(HomeStarted());
        },
        child: _buildHomeContent(context, state),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildHomeContent(BuildContext context, HomeLoaded state) {
    final catalog = state.catalogBooks;
    final academicBooks = catalog
        .where((b) => b.categories.any((c) =>
            c.toLowerCase().contains('textbook') ||
            c.toLowerCase().contains('academic') ||
            c.toLowerCase().contains('tech') ||
            c.toLowerCase().contains('study')))
        .toList();

    return SingleChildScrollView(
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. EDITORIAL HERO SECTION (Sign In / Get Started + Search + Catalog CTA)
          HomeHeroSection(
            onExplorePressed: _navigateToBrowse,
            onSellPressed: () {
              if (ApiService.isLoggedIn) {
                if (ApiService.isProvider) {
                  context.go('/sell');
                } else {
                  context.go('/provider');
                }
              } else {
                LoginRequiredDialog.show(context);
              }
            },
          ),

          // 2. PLATFORM BENEFITS BAR
          const HomeBenefitsBar(),

          // 3. USER ROLES & AUTHENTICATION ENTRY POINTS
          const HomeRolesEntrySection(),

          // 4. BROWSE BY CATEGORY
          HomeAnimatedCategorySection(
            onCategorySelected: (category) {
              context.read<HomeBloc>().add(HomeCategorySelected(category));
              context.go('/browse?category=${Uri.encodeComponent(category)}');
            },
          ),

          // 5. MARKETPLACE PREVIEW: COMMUNITY CATALOG CAROUSEL
          HomeBookCarousel(
            title: 'Community Catalog',
            subtitle: 'Curated titles from The Tactile Archive marketplace.',
            books: catalog,
          ),

          // 6. ACADEMIC & DEGREE TEXTBOOKS PREVIEW (if available)
          if (academicBooks.isNotEmpty)
            HomeBookCarousel(
              title: 'Academic & University Textbooks',
              subtitle: 'Peer-circulated textbooks and study references for every semester.',
              books: academicBooks,
            ),

          // 7. DEDICATED FEATURES SECTION (Book Renting + AI Discovery + Study & Verification Tools)
          const HomeFeaturesSection(),

          // 8. HOW IT WORKS (4-STEP WORKFLOW)
          const HomeStepsSection(),

          // 9. TRUST & COMMUNITY: EXCHANGE HUBS PREVIEW
          const HomeExchangeHubsPreview(),

          // 10. TRUST & COMMUNITY: WHY CHOOSE THE TACTILE ARCHIVE
          const HomeWhyChooseUsSection(),

          // 11. CIRCULAR SUSTAINABILITY & COMMUNITY IMPACT
          _buildSustainabilitySection(context),

          // 12. PROVIDER / SELLER CTA
          const HomeSellCtaSection(),

          // 13. THE TACTILE ARCHIVE FOOTER
          const HomeFooter(),

          // 14. BOTTOM CLEARANCE FOR MOBILE NAVBAR & FLOATING CHATBOT
          SizedBox(height: MediaQuery.of(context).padding.bottom + 85),
        ],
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
        'desc': 'Textbooks pass from semester to semester rather than gathering dust on shelves.',
        'color': DSColors.deepForestGreen,
      },
      {
        'icon': Icons.auto_stories,
        'title': 'Preserving Print Heritage',
        'desc': 'Beloved editions, literature, and study volumes reach new readers with every handoff.',
        'color': DSColors.mutedTerracotta,
      },
      {
        'icon': Icons.location_on,
        'title': 'Neighborhood Hubs',
        'desc': 'Local exchange points and smart lockers reduce packaging waste and transit distance.',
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
          const SizedBox(height: 14),
          Text(
            item['title'] as String,
            style: GoogleFonts.inter(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: DSColors.charcoal,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item['desc'] as String,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: DSColors.textMuted,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }
}
