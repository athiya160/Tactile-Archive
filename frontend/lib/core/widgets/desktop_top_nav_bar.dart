import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../features/cart/presentation/bloc/cart_bloc.dart';
import '../../features/cart/presentation/bloc/cart_state.dart';
import '../services/api_service.dart';
import '../tokens/app_tokens.dart';
import 'account_menu.dart';
import 'package:libri_flow/core/design_system/tokens/ds_colors.dart';
import 'package:libri_flow/core/design_system/tokens/ds_radius.dart';

class DesktopTopNavBar extends StatefulWidget {
  const DesktopTopNavBar({super.key});

  @override
  State<DesktopTopNavBar> createState() => _DesktopTopNavBarState();
}

class _DesktopTopNavBarState extends State<DesktopTopNavBar> {
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  final LayerLink _searchLayerLink = LayerLink();
  OverlayEntry? _searchOverlayEntry;

  @override
  void initState() {
    super.initState();
    _searchFocusNode.addListener(_onSearchFocusChanged);
  }

  void _onSearchFocusChanged() {
    if (_searchFocusNode.hasFocus) {
      _showSearchOverlay();
    } else {
      _hideSearchOverlay();
    }
  }

  void _showSearchOverlay() {
    if (_searchOverlayEntry != null) return;
    final overlayState = Overlay.of(context);
    _searchOverlayEntry = OverlayEntry(
      builder: (context) {
        return Positioned(
          width: 360,
          child: CompositedTransformFollower(
            link: _searchLayerLink,
            offset: const Offset(0, 48), // Height of search bar + 8px gap
            showWhenUnlinked: false,
            child: Material(
              elevation: 8,
              shadowColor: Colors.black.withOpacity(0.1),
              borderRadius: BorderRadius.circular(DSRadius.card),
              clipBehavior: Clip.antiAlias,
              child: Container(
                color: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: Text(
                        'Recent Searches',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    _buildSearchSuggestion('Flutter Development'),
                    _buildSearchSuggestion('Atomic Habits'),
                    _buildSearchSuggestion('Science Fiction'),
                    const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 12,
                      ),
                      child: Divider(height: 1),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 8,
                      ),
                      child: Text(
                        'Suggestions',
                        style: GoogleFonts.inter(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.onSurfaceVariant,
                          letterSpacing: 1.1,
                        ),
                      ),
                    ),
                    _buildSearchSuggestion('Best Sellers 2026'),
                    _buildSearchSuggestion('Award-winning Novels'),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
    overlayState.insert(_searchOverlayEntry!);
  }

  Widget _buildSearchSuggestion(String text) {
    return InkWell(
      onTap: () {
        _searchController.text = text;
        _searchFocusNode.unfocus();
        context.go('/browse?search=${Uri.encodeComponent(text)}');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            const FaIcon(
              FontAwesomeIcons.clockRotateLeft,
              size: 14,
              color: AppColors.onSurfaceVariant,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                text,
                style: GoogleFonts.inter(
                  fontSize: 14,
                  color: AppColors.onSurface,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _hideSearchOverlay() {
    _searchOverlayEntry?.remove();
    _searchOverlayEntry = null;
  }

  @override
  void dispose() {
    _hideSearchOverlay();
    _searchFocusNode.removeListener(_onSearchFocusChanged);
    _searchFocusNode.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final barWidth = MediaQuery.of(context).size.width;
    final isCompactDesktop = barWidth < 1260;
    final navGap = isCompactDesktop ? 12.0 : 16.0;
    final navFontSize = isCompactDesktop ? 13.5 : 14.5;

    return Container(
      color: Colors.white,
      child: Container(
        decoration: BoxDecoration(
          border: const Border(
            bottom: BorderSide(color: DSColors.softBorder, width: 1),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: 1400, // Updated max width
            ),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompactDesktop ? 16 : 24,
              ),
              child: SizedBox(
                height: 84,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // LOGO
                    InkWell(
                      onTap: () => context.go('/'),
                      hoverColor: Colors.transparent,
                      splashColor: Colors.transparent,
                      highlightColor: Colors.transparent,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          FaIcon(
                            FontAwesomeIcons.bookOpen,
                            color: AppColors.tertiary,
                            size: isCompactDesktop ? 18 : 20,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'The Tactile Archive',
                            style: GoogleFonts.playfairDisplay(
                              fontSize: isCompactDesktop ? 18 : 20,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primary,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(width: isCompactDesktop ? 16 : 24),

                    // CENTER NAV LINKS (All options scale cleanly to fit without clipping)
                    Expanded(
                      child: ListenableBuilder(
                        listenable: Listenable.merge([
                          ApiService.authState,
                          ApiService.experienceState,
                          ApiService.providerState,
                          ApiService.roleState,
                          ApiService.adminState,
                        ]),
                        builder: (context, _) {
                          final isAuth = ApiService.isLoggedIn;

                          return Align(
                            alignment: Alignment.centerLeft,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.start,
                                children: [
                                  _NavLink(
                                    label: 'Home',
                                    fontSize: navFontSize,
                                    isActive:
                                        location == '/' || location == '/home',
                                    onTap: () => context.go('/'),
                                  ),
                                  SizedBox(width: navGap),
                                  _NavLink(
                                    label: 'Browse',
                                    fontSize: navFontSize,
                                    isActive: location == '/browse',
                                    onTap: () => context.go('/browse'),
                                  ),
                                  SizedBox(width: navGap),
                                  _NavLink(
                                    label: 'Categories',
                                    fontSize: navFontSize,
                                    isActive: location == '/categories',
                                    onTap: () => context.go('/categories'),
                                  ),
                                  SizedBox(width: navGap),
                                  _NavLink(
                                    label: 'Exchange Hubs',
                                    fontSize: navFontSize,
                                    isActive: location == '/exchange-map',
                                    onTap: () => context.go('/exchange-map'),
                                  ),
                                  SizedBox(width: navGap),
                                  _NavLink(
                                    label: 'About Us',
                                    fontSize: navFontSize,
                                    isActive: location == '/about',
                                    onTap: () => context.go('/about'),
                                  ),
                                  SizedBox(width: navGap),
                                  _NavLink(
                                    label: 'Contact',
                                    fontSize: navFontSize,
                                    isActive: location == '/contact',
                                    onTap: () => context.go('/contact'),
                                  ),
                                  if (isAuth && ApiService.isProvider) ...[
                                    SizedBox(width: navGap),
                                    _NavLink(
                                      label: 'Manage Store',
                                      fontSize: navFontSize,
                                      isActive:
                                          location == '/provider' ||
                                          location == '/lender' ||
                                          location.startsWith('/sell'),
                                      onTap: () => context.go('/provider'),
                                    ),
                                  ],
                                  if (isAuth && ApiService.isAdmin) ...[
                                    SizedBox(width: navGap),
                                    _NavLink(
                                      label: 'Admin Hub',
                                      fontSize: navFontSize,
                                      isActive: location.startsWith('/admin'),
                                      onTap: () => context.go('/admin'),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    SizedBox(width: isCompactDesktop ? 12 : 18),

                    // RIGHT SIDE: SEARCH & NAV ICONS
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // SEARCH BAR
                        CompositedTransformTarget(
                          link: _searchLayerLink,
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeOutCubic,
                            width: _searchFocusNode.hasFocus
                                ? (isCompactDesktop ? 190 : 240)
                                : (isCompactDesktop ? 136 : 168),
                            height: 40,
                            decoration: BoxDecoration(
                              color: _searchFocusNode.hasFocus
                                  ? Colors.white
                                  : AppColors.surfaceContainerHighest
                                        .withOpacity(0.5),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: _searchFocusNode.hasFocus
                                    ? AppColors.tertiary.withOpacity(0.5)
                                    : Colors.transparent,
                                width: 1,
                              ),
                              boxShadow: _searchFocusNode.hasFocus
                                  ? [
                                      BoxShadow(
                                        color: AppColors.tertiary.withOpacity(
                                          0.1,
                                        ),
                                        blurRadius: 8,
                                        spreadRadius: 2,
                                      ),
                                    ]
                                  : [],
                            ),
                            child: Row(
                              children: [
                                const Padding(
                                  padding: EdgeInsets.only(left: 16, right: 12),
                                  child: FaIcon(
                                    FontAwesomeIcons.magnifyingGlass,
                                    size: 14,
                                    color: AppColors.onSurfaceVariant,
                                  ),
                                ),
                                Expanded(
                                  child: TextField(
                                    controller: _searchController,
                                    focusNode: _searchFocusNode,
                                    onSubmitted: (value) {
                                      _searchFocusNode.unfocus();
                                      if (value.isNotEmpty) {
                                        context.go(
                                          '/browse?search=${Uri.encodeComponent(value)}',
                                        );
                                      }
                                    },
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      color: AppColors.onSurface,
                                      fontWeight: FontWeight.w500,
                                    ),
                                    decoration: InputDecoration(
                                      hintText:
                                          'Search books, authors, ISBN...',
                                      hintStyle: GoogleFonts.inter(
                                        color: AppColors.onSurfaceVariant
                                            .withOpacity(0.8),
                                        fontSize: 14,
                                        fontWeight: FontWeight.w400,
                                      ),
                                      border: InputBorder.none,
                                      isDense: true,
                                      contentPadding:
                                          const EdgeInsets.symmetric(
                                            vertical: 10,
                                          ),
                                    ),
                                  ),
                                ),
                                if (_searchController.text.isNotEmpty)
                                  InkWell(
                                    onTap: () {
                                      _searchController.clear();
                                      setState(() {});
                                    },
                                    borderRadius: BorderRadius.circular(
                                      DSRadius.card,
                                    ),
                                    child: const Padding(
                                      padding: EdgeInsets.all(12),
                                      child: FaIcon(
                                        FontAwesomeIcons.xmark,
                                        size: 14,
                                        color: AppColors.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                        SizedBox(width: isCompactDesktop ? 12 : 18),

                        _IconBtn(
                          icon: FontAwesomeIcons.heart,
                          tooltip: 'Saved Books',
                          onTap: () => context.go('/favorites'),
                        ),
                        SizedBox(width: isCompactDesktop ? 10 : 14),
                        ValueListenableBuilder<bool>(
                          valueListenable: ApiService.authState,
                          builder: (context, isLoggedIn, _) {
                            return BlocBuilder<CartBloc, CartState>(
                              builder: (context, cartState) {
                                int count = 0;
                                if (isLoggedIn && cartState is CartLoaded) {
                                  count = cartState.cart.items.fold(
                                    0,
                                    (sum, i) => sum + i.quantity,
                                  );
                                }
                                return _IconBtn(
                                  icon: Icons.shopping_bag_outlined,
                                  tooltip: 'Cart',
                                  badgeCount: count,
                                  onTap: () => context.go('/cart'),
                                );
                              },
                            );
                          },
                        ),
                        SizedBox(width: isCompactDesktop ? 12 : 18),

                        // AUTH BUTTON / AVATAR
                        ValueListenableBuilder<bool>(
                          valueListenable: ApiService.authState,
                          builder: (context, isLoggedIn, child) {
                            if (isLoggedIn) {
                              return AccountMenuButton(
                                key: const ValueKey(
                                  'desktop_account_menu_button',
                                ),
                                offset: const Offset(0, 56),
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                      color: AppColors.tertiary.withOpacity(
                                        0.3,
                                      ),
                                      width: 2,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 16,
                                        backgroundColor: AppColors.tertiary
                                            .withOpacity(0.2),
                                        child: Text(
                                          (ApiService.userName ?? 'U')[0]
                                              .toUpperCase(),
                                          style: GoogleFonts.inter(
                                            color: AppColors.primary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth: 105,
                                        ),
                                        child: Text(
                                          ApiService.userName ?? 'User',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.inter(
                                            fontWeight: FontWeight.w600,
                                            color: AppColors.primary,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      const Icon(
                                        Icons.keyboard_arrow_down,
                                        color: AppColors.primary,
                                        size: 18,
                                      ),
                                      const SizedBox(width: 4),
                                    ],
                                  ),
                                ),
                              );
                            }

                            return Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                TextButton(
                                  onPressed: () => context.push('/login'),
                                  style: TextButton.styleFrom(
                                    foregroundColor: DSColors.deepForestGreen,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 14,
                                    ),
                                  ),
                                  child: Text(
                                    'Sign In',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ElevatedButton(
                                  onPressed: () => context.push('/register'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.primary,
                                    foregroundColor: AppColors.onPrimary,
                                    elevation: 2,
                                    shadowColor: AppColors.primary.withOpacity(
                                      0.3,
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 14,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                  child: Text(
                                    'Get Started',
                                    style: GoogleFonts.inter(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavLink extends StatefulWidget {
  final String label;
  final double fontSize;
  final bool isActive;
  final VoidCallback onTap;

  const _NavLink({
    required this.label,
    this.fontSize = 14.5,
    required this.isActive,
    required this.onTap,
  });

  @override
  State<_NavLink> createState() => _NavLinkState();
}

class _NavLinkState extends State<_NavLink> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        child: Container(
          height: 88, // Match navbar height for full hit area
          alignment: Alignment.center,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                widget.label,
                style: GoogleFonts.inter(
                  fontSize: widget.fontSize,
                  fontWeight: widget.isActive
                      ? FontWeight.w700
                      : FontWeight.w600,
                  color: widget.isActive || _hovered
                      ? AppColors.primary
                      : AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 4),
              // Animated underline
              AnimatedOpacity(
                duration: const Duration(milliseconds: 200),
                opacity: widget.isActive || _hovered ? 1.0 : 0.0,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  height: 3,
                  width: widget.isActive ? 24 : (_hovered ? 16 : 0),
                  decoration: BoxDecoration(
                    color: AppColors.tertiary,
                    borderRadius: BorderRadius.circular(4),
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

class _IconBtn extends StatefulWidget {
  final dynamic icon;
  final VoidCallback onTap;
  final String tooltip;
  final int? badgeCount;

  const _IconBtn({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.badgeCount,
  });

  @override
  State<_IconBtn> createState() => _IconBtnState();
}

class _IconBtnState extends State<_IconBtn> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final iconColor = _hovered
        ? AppColors.tertiary
        : AppColors.primary.withValues(alpha: 0.8);
    Widget iconChild = widget.icon is IconData
        ? Icon(widget.icon as IconData, size: 22, color: iconColor)
        : FaIcon(widget.icon, size: 22, color: iconColor);

    if (widget.badgeCount != null && widget.badgeCount! > 0) {
      iconChild = Stack(
        clipBehavior: Clip.none,
        children: [
          iconChild,
          Positioned(
            top: -6,
            right: -8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
              decoration: BoxDecoration(
                color: DSColors.accentTerracotta,
                borderRadius: BorderRadius.circular(DSRadius.md),
                boxShadow: [
                  BoxShadow(
                    color: DSColors.accentTerracotta.withOpacity(0.35),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
              child: Center(
                child: Text(
                  widget.badgeCount! > 99 ? '99+' : '${widget.badgeCount}',
                  style: GoogleFonts.inter(
                    color: Colors.white,
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    }

    return Tooltip(
      message: widget.tooltip,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: GestureDetector(
          onTap: widget.onTap,
          child: AnimatedScale(
            scale: _hovered ? 1.1 : 1.0,
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutBack,
            child: iconChild,
          ),
        ),
      ),
    );
  }
}
