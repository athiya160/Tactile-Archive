import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import '../../features/ai/presentation/pages/archive_ai_page.dart';
import '../design_system/tokens/ds_colors.dart';

/// Floating AI Chatbot widget supporting both standalone usage and
/// integration inside [GlobalChatbotOverlay].
///
/// Features:
/// - Fixed viewport positioning without page scrolling interference.
/// - Distinct desktop (pill) and mobile (circular FAB) presentation.
/// - Responsive panel modal with conversation preservation.
/// - Context-aware prompt support passed to [ArchiveAIPage].
class FloatingChatbot extends StatefulWidget {
  final String? currentRoute;
  final bool? isOpen;
  final ValueChanged<bool>? onToggle;
  final ValueChanged<Offset>? onDragDelta;
  final VoidCallback? onResetPosition;

  const FloatingChatbot({
    super.key,
    this.currentRoute,
    this.isOpen,
    this.onToggle,
    this.onDragDelta,
    this.onResetPosition,
  });

  @override
  State<FloatingChatbot> createState() => _FloatingChatbotState();
}

class _FloatingChatbotState extends State<FloatingChatbot> {
  bool _internalIsOpen = false;

  bool get _isOpen => widget.isOpen ?? _internalIsOpen;

  void _toggleChat() {
    final next = !_isOpen;
    if (widget.onToggle != null) {
      widget.onToggle!(next);
    } else {
      setState(() => _internalIsOpen = next);
    }
  }

  Widget _wrapDraggable(Widget child) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onPanUpdate: widget.onDragDelta != null
          ? (details) => widget.onDragDelta!(details.delta)
          : null,
      child: child,
    );
  }

  Widget _withOptionalTooltip(String message, Widget child) {
    if (Overlay.maybeOf(context) != null) {
      return Tooltip(message: message, child: child);
    }
    return child;
  }

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final screenWidth = mediaQuery.size.width;
    final isDesktop = screenWidth >= 700;

    if (!_isOpen) {
      if (!isDesktop) {
        return Semantics(
          button: true,
          label: 'Ask Clio · Archive AI Floating Launcher',
          child: _wrapDraggable(
            Container(
              key: const ValueKey('floating_chatbot_launcher_mobile'),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: DSColors.forestGreen.withValues(alpha: 0.4),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: _withOptionalTooltip(
                'Ask Clio · Archive AI (drag to move)',
                SizedBox(
                  width: 50,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: _toggleChat,
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      shape: const CircleBorder(),
                      backgroundColor: DSColors.forestGreen,
                      elevation: 5,
                      side: const BorderSide(
                        color: Color(0xFFD4AF37),
                        width: 1.5,
                      ),
                    ),
                    child: const FaIcon(
                      FontAwesomeIcons.wandMagicSparkles,
                      size: 19,
                      color: Color(0xFFFFD700),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      return Semantics(
        button: true,
        label: 'Ask Clio · Archive AI Floating Launcher',
        child: _wrapDraggable(
          Container(
            key: const ValueKey('floating_chatbot_launcher_desktop'),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              boxShadow: [
                BoxShadow(
                  color: DSColors.forestGreen.withValues(alpha: 0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: _withOptionalTooltip(
              'Click to open • Drag to move anywhere',
              ElevatedButton.icon(
                onPressed: _toggleChat,
                style: ElevatedButton.styleFrom(
                  backgroundColor: DSColors.forestGreen,
                  foregroundColor: Colors.white,
                  elevation: 4,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  side: const BorderSide(color: Color(0xFFD4AF37), width: 1.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
                icon: const FaIcon(
                  FontAwesomeIcons.wandMagicSparkles,
                  size: 14,
                  color: Color(0xFFFFD700),
                ),
                label: Text(
                  'Ask Archive AI',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    letterSpacing: 0.2,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final dialogWidth = isDesktop
        ? 420.0
        : (screenWidth - 24.0).clamp(280.0, 480.0);
    final keyboardHeight = mediaQuery.viewInsets.bottom;
    final paddingTop = mediaQuery.padding.top;
    final availableHeight =
        mediaQuery.size.height - keyboardHeight - paddingTop - 32.0;
    final dialogHeight = isDesktop
        ? 616.0
        : availableHeight.clamp(280.0, 596.0);

    return Material(
      color: Colors.transparent,
      child: Container(
        key: const ValueKey('floating_chatbot_panel'),
        width: dialogWidth,
        height: dialogHeight,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFFD4AF37).withValues(alpha: 0.4),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.22),
              blurRadius: 22,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Column(
            children: [
              // Interactive drag handle bar so users can reposition the chat window anywhere
              MouseRegion(
                cursor: SystemMouseCursors.grab,
                child: GestureDetector(
                  key: const ValueKey('chatbot_drag_handle'),
                  behavior: HitTestBehavior.opaque,
                  onPanUpdate: widget.onDragDelta != null
                      ? (details) => widget.onDragDelta!(details.delta)
                      : null,
                  onDoubleTap: widget.onResetPosition,
                  child: Container(
                    height: 22,
                    width: double.infinity,
                    color: const Color(0xFF142B22),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 34,
                          height: 4,
                          decoration: BoxDecoration(
                            color: const Color(
                              0xFFD4AF37,
                            ).withValues(alpha: 0.65),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                // Isolated Navigator (with HeroControllerScope.none) gives
                // tooltips, menus, and Clear-History dialogs an Overlay &
                // Navigator without sharing GoRouter's HeroController.
                child: HeroControllerScope.none(
                  child: Navigator(
                    onGenerateRoute: (_) => PageRouteBuilder(
                      transitionDuration: Duration.zero,
                      reverseTransitionDuration: Duration.zero,
                      pageBuilder: (_, _, _) => ArchiveAIPage(
                        isDrawerMode: true,
                        currentRoute: widget.currentRoute,
                        onClose: _toggleChat,
                        onHeaderDragDelta: widget.onDragDelta,
                        onHeaderDoubleTap: widget.onResetPosition,
                      ),
                    ),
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
