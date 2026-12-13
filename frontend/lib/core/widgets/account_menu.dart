import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../router/app_router.dart';
import '../services/api_service.dart';
import '../services/google_auth_service.dart';
import '../tokens/app_tokens.dart';

/// Actions exposed in the unified authenticated account menu across desktop and mobile.
enum AccountMenuAction {
  myProfile,
  myOrders,
  livingBookshelf,
  savedBooks,
  accountSettings,
  manageStore,
  adminHub,
  signOut,
}

/// Shared session actions ensuring one consistent sign-out flow across
/// desktop nav, mobile avatar menu, mobile drawer, Profile, Account Settings,
/// and Provider Dashboard.
class AccountSessionActions {
  const AccountSessionActions._();

  /// Signs out from Google OAuth and LibriFlow backend/local session state,
  /// then navigates to the public marketplace homepage (`/`).
  static Future<void> signOut(
    BuildContext context, {
    GoRouter? routerOverride,
  }) async {
    GoRouter? router = routerOverride;
    if (router == null) {
      try {
        router = GoRouter.of(context);
      } catch (_) {
        router = null;
      }
    }

    await GoogleAuthService.signOut();

    if (router != null) {
      router.go('/');
    } else if (context.mounted) {
      try {
        GoRouter.of(context).go('/');
      } catch (_) {
        AppRouter.router.go('/');
      }
    }
  }

  /// Renders a defensive sign-in guard if a protected account or profile page
  /// is ever reached after logout (e.g. during back-navigation transitions).
  static Widget buildSignedOutGuard(
    BuildContext context, {
    String title = 'Sign In Required',
  }) {
    return Scaffold(
      backgroundColor: AppColors.warmCream,
      appBar: AppBar(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        title: Text(
          title,
          style: GoogleFonts.playfairDisplay(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const FaIcon(
                FontAwesomeIcons.lock,
                size: 36,
                color: AppColors.primary,
              ),
              const SizedBox(height: 16),
              Text(
                'You are signed out',
                style: GoogleFonts.playfairDisplay(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Sign in again or return to the public marketplace.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () {
                  final router = GoRouter.maybeOf(context);
                  if (router != null) {
                    router.go('/');
                  } else {
                    AppRouter.router.go('/');
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Go to Marketplace'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Consistent authenticated account menu button used on both Desktop and Mobile headers.
class AccountMenuButton extends StatelessWidget {
  final Widget child;
  final Offset offset;

  const AccountMenuButton({
    super.key,
    required this.child,
    this.offset = const Offset(0, 56),
  });

  PopupMenuItem<AccountMenuAction> _buildItem(
    AccountMenuAction value,
    FaIconData icon,
    String label, {
    bool isDestructive = false,
  }) {
    final color = isDestructive ? const Color(0xFFDC2626) : AppColors.onSurface;
    return PopupMenuItem<AccountMenuAction>(
      value: value,
      child: Row(
        children: [
          FaIcon(
            icon,
            size: 16,
            color: isDestructive ? color : AppColors.primary,
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.inter(
                fontSize: 14,
                color: color,
                fontWeight: isDestructive ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleSelected(
    BuildContext context,
    AccountMenuAction action,
  ) async {
    switch (action) {
      case AccountMenuAction.myProfile:
        context.go('/profile');
        break;
      case AccountMenuAction.myOrders:
        context.go('/order-history');
        break;
      case AccountMenuAction.livingBookshelf:
        context.go('/library');
        break;
      case AccountMenuAction.savedBooks:
        context.go('/favorites');
        break;
      case AccountMenuAction.accountSettings:
        context.go('/account-settings');
        break;
      case AccountMenuAction.manageStore:
        if (ApiService.isProvider) {
          context.go('/provider');
        } else {
          context.go('/profile');
        }
        break;
      case AccountMenuAction.adminHub:
        if (ApiService.isAdmin) {
          context.go('/admin');
        }
        break;
      case AccountMenuAction.signOut:
        await AccountSessionActions.signOut(context);
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        ApiService.authState,
        ApiService.experienceState,
        ApiService.providerState,
        ApiService.roleState,
        ApiService.adminState,
        ApiService.userTypeState,
      ]),
      builder: (context, _) {
        final isProv = ApiService.isProvider;
        final isAdmin = ApiService.isAdmin;

        return PopupMenuButton<AccountMenuAction>(
          tooltip: 'Account Menu',
          offset: offset,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          onSelected: (action) => _handleSelected(context, action),
          itemBuilder: (context) {
            return [
              _buildItem(
                AccountMenuAction.myProfile,
                FontAwesomeIcons.user,
                'My Profile',
              ),
              _buildItem(
                AccountMenuAction.myOrders,
                FontAwesomeIcons.receipt,
                'My Orders',
              ),
              _buildItem(
                AccountMenuAction.livingBookshelf,
                FontAwesomeIcons.bookOpen,
                'Living Bookshelf',
              ),
              _buildItem(
                AccountMenuAction.savedBooks,
                FontAwesomeIcons.heart,
                'Saved Books',
              ),
              _buildItem(
                AccountMenuAction.accountSettings,
                FontAwesomeIcons.gear,
                'Account Settings',
              ),
              if (isProv)
                _buildItem(
                  AccountMenuAction.manageStore,
                  FontAwesomeIcons.store,
                  'Manage Store',
                ),
              if (isAdmin)
                _buildItem(
                  AccountMenuAction.adminHub,
                  FontAwesomeIcons.shieldHalved,
                  'Admin Hub',
                ),
              const PopupMenuDivider(),
              _buildItem(
                AccountMenuAction.signOut,
                FontAwesomeIcons.arrowRightFromBracket,
                'Sign Out',
                isDestructive: true,
              ),
            ];
          },
          child: child,
        );
      },
    );
  }
}
