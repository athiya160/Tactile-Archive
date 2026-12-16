import 'package:flutter/material.dart';
import '../router/app_router.dart';
import 'floating_chatbot.dart';

/// Application-level overlay that renders a globally accessible, responsive,
/// floating AI chatbot fixed to the viewport across customer, book-detail,
/// provider, and admin routes.
///
/// It suppresses the launcher on payment/checkout and authentication routes,
/// remains strictly fixed in the viewport during vertical page scrolling,
/// and prevents duplicate chatbot instances across shell and nested routes.
class GlobalChatbotOverlay extends StatefulWidget {
  final Widget? child;

  const GlobalChatbotOverlay({super.key, this.child});

  /// Extracts the current matched URI path safely from GoRouter.
  static String getCurrentPath() {
    try {
      final loc = AppRouter.router.routerDelegate.currentConfiguration.uri.path;
      if (loc.isNotEmpty) return loc;
    } catch (_) {}
    try {
      final loc = AppRouter.router.routeInformationProvider.value.uri.path;
      if (loc.isNotEmpty) return loc;
    } catch (_) {}
    return '/';
  }

  /// Evaluates whether the floating chatbot launcher should be visible.
  /// Visible everywhere across the app (homepage, customer, reader, student,
  /// lender/provider dashboards, marketplace, cart, checkout, details, profile),
  /// and suppressed only on the standalone full-screen /archive-ai route to prevent duplication.
  static bool shouldShowChatbot(String path) {
    if (path.isEmpty) return true;
    final normalized = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;

    if (normalized == '/archive-ai') {
      return false;
    }

    return true;
  }

  /// Determines whether the current route belongs to the indexed shell navigation
  /// which contains the bottom navigation bar on mobile (~60-70px height).
  static bool isShellRoute(String path) {
    if (path.isEmpty) return true;
    final normalized = path.endsWith('/') && path.length > 1
        ? path.substring(0, path.length - 1)
        : path;

    const shellPrefixes = [
      '/',
      '/home',
      '/customer',
      '/student',
      '/reader',
      '/browse',
      '/explore',
      '/library',
      '/favorites',
      '/saved',
      '/exchange-map',
      '/profile',
      '/account',
      '/categories',
      '/about',
      '/contact',
      '/terms-and-conditions',
      '/privacy-policy',
      '/shipping-policy',
    ];

    if (shellPrefixes.contains(normalized)) return true;
    for (final prefix in shellPrefixes) {
      if (prefix != '/' && normalized.startsWith(prefix)) return true;
    }
    return false;
  }

  @override
  State<GlobalChatbotOverlay> createState() => _GlobalChatbotOverlayState();
}

class _GlobalChatbotOverlayState extends State<GlobalChatbotOverlay> {
  bool _isChatOpen = false;
  double? _customRight;
  double? _customBottom;

  void _handleToggle(bool open) {
    if (_isChatOpen != open) {
      setState(() {
        _isChatOpen = open;
      });
    }
  }

  void _handleDrag(
    Offset delta, {
    required Size screenSize,
    required double widgetWidth,
    required double widgetHeight,
    required double baseRight,
    required double baseBottom,
  }) {
    final maxRight = (screenSize.width - widgetWidth - 8.0).clamp(
      8.0,
      screenSize.width,
    );
    final maxBottom = (screenSize.height - widgetHeight - 8.0).clamp(
      8.0,
      screenSize.height,
    );
    final curRight = _customRight ?? baseRight;
    final curBottom = _customBottom ?? baseBottom;

    setState(() {
      _customRight = (curRight - delta.dx).clamp(8.0, maxRight);
      _customBottom = (curBottom - delta.dy).clamp(8.0, maxBottom);
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentPath = GlobalChatbotOverlay.getCurrentPath();
    final showChatbot = GlobalChatbotOverlay.shouldShowChatbot(currentPath);

    final mediaQuery = MediaQuery.of(context);
    final screenSize = mediaQuery.size;
    final screenWidth = screenSize.width;
    final isDesktop = screenWidth >= 700;
    final hasBottomNavBar = screenWidth < 1024;
    final isShell = GlobalChatbotOverlay.isShellRoute(currentPath);
    final paddingBottom = mediaQuery.padding.bottom;
    final keyboardHeight = mediaQuery.viewInsets.bottom;

    // Default docked coordinates respecting mobile bottom navigation & keyboard.
    final defaultBottom = !hasBottomNavBar
        ? 24.0
        : (_isChatOpen
              ? (8.0 + keyboardHeight)
              : (isShell ? (70.0 + paddingBottom) : (24.0 + paddingBottom)));
    final defaultRight = isDesktop ? 24.0 : (_isChatOpen ? 12.0 : 10.0);

    final widgetWidth = _isChatOpen
        ? (isDesktop ? 420.0 : (screenWidth - 24.0).clamp(280.0, 480.0))
        : (isDesktop ? 175.0 : 50.0);
    final availableHeight =
        screenSize.height - keyboardHeight - mediaQuery.padding.top - 32.0;
    final widgetHeight = _isChatOpen
        ? (isDesktop ? 616.0 : availableHeight.clamp(280.0, 596.0))
        : 50.0;

    final maxRight = (screenWidth - widgetWidth - 8.0).clamp(8.0, screenWidth);
    final maxBottom = (screenSize.height - widgetHeight - 8.0).clamp(
      8.0,
      screenSize.height,
    );

    final rightOffset = (_customRight ?? defaultRight).clamp(8.0, maxRight);
    final bottomOffset = (_customBottom ?? defaultBottom).clamp(8.0, maxBottom);

    return Stack(
      children: [
        if (widget.child != null) widget.child!,
        if (showChatbot)
          Positioned(
            key: const ValueKey('global_floating_chatbot_positioned'),
            right: rightOffset,
            bottom: bottomOffset,
            child: FloatingChatbot(
              key: const ValueKey('global_floating_chatbot'),
              currentRoute: currentPath,
              isOpen: _isChatOpen,
              onToggle: _handleToggle,
              onDragDelta: (delta) => _handleDrag(
                delta,
                screenSize: screenSize,
                widgetWidth: widgetWidth,
                widgetHeight: widgetHeight,
                baseRight: defaultRight,
                baseBottom: defaultBottom,
              ),
              onResetPosition: () => setState(() {
                _customRight = null;
                _customBottom = null;
              }),
            ),
          ),
      ],
    );
  }
}
