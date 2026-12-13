import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/design_system/design_system.dart';
import '../../../../core/services/api_service.dart';
import '../../domain/entities/book.dart';
import 'home_book_carousel.dart';

/// Persona-Aware Marketplace Strip rendered cleanly on the shared HomePage.
/// - Visitors: General marketplace introduction + Sign In / Get Started actions.
/// - Customers: Personalized greeting + General-Reading recommendations + Living Bookshelf & Concierge.
/// - Students: Academic recommendations + Student tools quick bar + Explore All.
/// - Providers (additive with any role): Optional Manage Store entry banner.
class HomePersonaSection extends StatelessWidget {
  final List<Book> catalogBooks;
  final List<Book> featuredBooks;

  const HomePersonaSection({
    super.key,
    required this.catalogBooks,
    required this.featuredBooks,
  });

  static bool isAcademicBook(Book b) {
    final cats = [
      b.category,
      ...b.categories,
    ].map((c) => c.toLowerCase()).toList();
    final titleLower = b.title.toLowerCase();
    return cats.any(
          (lower) =>
              lower.contains('textbook') ||
              lower.contains('academic') ||
              lower.contains('computer') ||
              lower.contains('engineering') ||
              lower.contains('math') ||
              (lower.contains('science') &&
                  !lower.contains('science fiction')) ||
              lower.contains('tech') ||
              lower.contains('study'),
        ) ||
        titleLower.contains('calculus') ||
        titleLower.contains('algorithm') ||
        titleLower.contains('architecture');
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ApiService.authState,
        ApiService.userTypeState,
        ApiService.experienceState,
        ApiService.providerState,
        ApiService.roleState,
      ]),
      builder: (context, _) {
        final isLoggedIn = ApiService.isLoggedIn;
        final isProvider = isLoggedIn && ApiService.isProvider;
        final isStudent = isLoggedIn && ApiService.userType == UserType.student;
        final isCustomer = isLoggedIn && !isStudent;

        final allBooks = <Book>[
          ...featuredBooks,
          for (final b in catalogBooks)
            if (!featuredBooks.any((f) => f.id == b.id)) b,
        ];

        final academicPicks = allBooks.where(isAcademicBook).toList();
        final generalPicks = allBooks.where((b) => !isAcademicBook(b)).toList();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Optional Manage Store banner only for approved and enabled Providers
            if (isProvider) _buildProviderBanner(context),

            if (!isLoggedIn)
              _buildVisitorBanner(context)
            else if (isStudent) ...[
              _buildStudentToolsStrip(context),
              if (academicPicks.isNotEmpty)
                HomeBookCarousel(
                  eyebrow: 'ACADEMIC FOCUS',
                  title: 'Recommended for Your Studies',
                  subtitle:
                      'Peer-circulated textbooks, computer science, and degree references.',
                  books: academicPicks,
                  viewAllRoute: '/browse?category=Academic%20Textbooks',
                ),
            ] else if (isCustomer) ...[
              _buildCustomerWelcomeStrip(context),
              if (generalPicks.isNotEmpty || allBooks.isNotEmpty)
                HomeBookCarousel(
                  eyebrow: 'GENERAL READING PICKS',
                  title: 'Recommended for You',
                  subtitle:
                      'Fiction, romance, classics, and standout editions across the archive.',
                  books: generalPicks.isNotEmpty ? generalPicks : allBooks,
                  viewAllRoute: '/browse?scope=all',
                ),
            ],
          ],
        );
      },
    );
  }

  Widget _buildSectionContainer(BuildContext context, {required Widget child}) {
    final isMobile = MediaQuery.of(context).size.width < 640;
    return Container(
      width: double.infinity,
      color: DSColors.warmIvory,
      padding: EdgeInsets.fromLTRB(
        isMobile ? 16 : 24,
        18,
        isMobile ? 16 : 24,
        8,
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: child,
        ),
      ),
    );
  }

  Widget _buildVisitorBanner(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    return _buildSectionContainer(
      context,
      child: Container(
        padding: EdgeInsets.all(isMobile ? 18 : 24),
        decoration: BoxDecoration(
          color: DSColors.paperWhite,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: DSColors.softBorder),
          boxShadow: [
            BoxShadow(
              color: DSColors.charcoal.withValues(alpha: 0.03),
              blurRadius: 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: isMobile
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _visitorIntroText(),
                  const SizedBox(height: 16),
                  _visitorIntroActions(context),
                ],
              )
            : Row(
                children: [
                  Expanded(child: _visitorIntroText()),
                  const SizedBox(width: 24),
                  _visitorIntroActions(context),
                ],
              ),
      ),
    );
  }

  Widget _visitorIntroText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'MARKETPLACE ACCESS',
          style: GoogleFonts.inter(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.1,
            color: DSColors.antiqueGold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'One Marketplace for Customers, Students & Providers',
          style: GoogleFonts.playfairDisplay(
            fontSize: 21,
            fontWeight: FontWeight.w700,
            color: DSColors.deepForestGreen,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Browse freely without signing in, or create a free account to save books, place orders, track study schedules, or list your own shelves.',
          style: GoogleFonts.inter(
            fontSize: 13.5,
            color: DSColors.textLight,
            height: 1.45,
          ),
        ),
      ],
    );
  }

  Widget _visitorIntroActions(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        ElevatedButton(
          onPressed: () => context.push('/register'),
          style: ElevatedButton.styleFrom(
            backgroundColor: DSColors.deepForestGreen,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            elevation: 0,
          ),
          child: Text(
            'Get Started',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
        OutlinedButton(
          onPressed: () => context.push('/login'),
          style: OutlinedButton.styleFrom(
            foregroundColor: DSColors.deepForestGreen,
            side: const BorderSide(color: DSColors.deepForestGreen),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          child: Text(
            'Sign In',
            style: GoogleFonts.inter(fontWeight: FontWeight.w700, fontSize: 13),
          ),
        ),
      ],
    );
  }

  Widget _buildProviderBanner(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 700;
    return _buildSectionContainer(
      context,
      child: Container(
        padding: EdgeInsets.all(isMobile ? 16 : 20),
        decoration: BoxDecoration(
          color: DSColors.paperWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: DSColors.antiqueGold.withValues(alpha: 0.65),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: DSColors.antiqueGold.withValues(alpha: 0.08),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Wrap(
          spacing: 16,
          runSpacing: 12,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: DSColors.warmGoldLight,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(
                    Icons.storefront_rounded,
                    color: DSColors.deepForestGreen,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Provider Storefront Active',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: DSColors.deepForestGreen,
                        ),
                      ),
                      Text(
                        'Manage your book inventory, rental requests, and fulfillment.',
                        style: GoogleFonts.inter(
                          fontSize: 12.5,
                          color: DSColors.textLight,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                ElevatedButton.icon(
                  onPressed: () => context.go('/provider'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: DSColors.deepForestGreen,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    elevation: 0,
                  ),
                  icon: const Icon(
                    Icons.dashboard_customize_outlined,
                    size: 16,
                  ),
                  label: Text(
                    'Manage Store',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontSize: 13,
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => context.push('/sell'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: DSColors.deepForestGreen,
                    side: const BorderSide(color: DSColors.softBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  icon: const Icon(Icons.add_circle_outline, size: 16),
                  label: Text(
                    'List a Book',
                    style: GoogleFonts.inter(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCustomerWelcomeStrip(BuildContext context) {
    final name = ApiService.userName ?? 'Collector';
    return _buildSectionContainer(
      context,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        decoration: BoxDecoration(
          color: DSColors.paperWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DSColors.softBorder),
        ),
        child: Wrap(
          spacing: 12,
          runSpacing: 10,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Welcome back, $name',
                  style: GoogleFonts.playfairDisplay(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: DSColors.deepForestGreen,
                  ),
                ),
                Text(
                  'Explore curated general-reading editions across Buy, Rent, and Borrow.',
                  style: GoogleFonts.inter(
                    fontSize: 12.5,
                    color: DSColors.textLight,
                  ),
                ),
              ],
            ),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _quickPill(
                  icon: Icons.bookmarks_outlined,
                  label: 'Living Bookshelf',
                  onTap: () => context.go('/library'),
                ),
                _quickPill(
                  icon: Icons.favorite_border_rounded,
                  label: 'Saved Books',
                  onTap: () => context.go('/favorites'),
                ),
                _quickPill(
                  icon: Icons.receipt_long_outlined,
                  label: 'My Orders',
                  onTap: () => context.go('/order-history'),
                ),
                _quickPill(
                  icon: Icons.auto_awesome_outlined,
                  label: 'Reading Concierge',
                  onTap: () => context.push('/ai-concierge'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStudentToolsStrip(BuildContext context) {
    return _buildSectionContainer(
      context,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: DSColors.paperWhite,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: DSColors.softBorder),
        ),
        child: Column(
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
                        'STUDENT TOOLS',
                        style: GoogleFonts.inter(
                          fontSize: 10,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.0,
                          color: DSColors.deepForestGreen,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Study & Textbook Shortcuts',
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: DSColors.charcoal,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => context.go('/student'),
                  child: Text(
                    'Open Student Hub →',
                    style: GoogleFonts.inter(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: DSColors.deepForestGreen,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 8,
              children: [
                _quickPill(
                  icon: Icons.school_outlined,
                  label: 'Student Hub',
                  onTap: () => context.go('/student'),
                ),
                _quickPill(
                  icon: Icons.calendar_month_outlined,
                  label: 'Semester Planner',
                  onTap: () => context.push('/semester-planner'),
                ),
                _quickPill(
                  icon: Icons.psychology_outlined,
                  label: 'AI Study Assistant',
                  onTap: () => context.push('/study-assistant'),
                ),
                _quickPill(
                  icon: Icons.document_scanner_outlined,
                  label: 'Shelf Scanner',
                  onTap: () => context.push('/shelf-scanner'),
                ),
                _quickPill(
                  icon: Icons.explore_outlined,
                  label: 'Explore All',
                  onTap: () => context.go('/browse?explore_all=true'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _quickPill({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: DSColors.warmIvory,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: DSColors.softBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 15, color: DSColors.deepForestGreen),
            const SizedBox(width: 6),
            Text(
              label,
              style: GoogleFonts.inter(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: DSColors.charcoal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
