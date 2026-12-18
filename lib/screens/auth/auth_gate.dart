import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/constants/app_colors.dart';
import '../../services/auth_service.dart';
import '../../services/directory_service.dart';
import '../../services/feed_service.dart';
import '../../services/profile_service.dart';
import '../../services/supabase_service.dart';
import '../home_navigation_screen.dart';
import '../onboarding/onboarding_wizard_screen.dart';
import 'auth_screen.dart';
import 'set_new_password_screen.dart';

class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  final _profileService = ProfileService();
  StreamSubscription<AuthState>? _authSubscription;

  Session? _session;
  String? _currentUserId;
  bool _isLoading = true;
  bool _needsOnboarding = false;
  bool _isPasswordRecovery = false;

  @override
  void initState() {
    super.initState();
    ProfileService.onboardingStateVersion
        .addListener(_handleOnboardingVersionChanged);
    if (SupabaseService.isInitialized) {
      _initAuth();
    } else {
      _isLoading = false;
    }
  }

  @override
  void dispose() {
    ProfileService.onboardingStateVersion
        .removeListener(_handleOnboardingVersionChanged);
    _authSubscription?.cancel();
    super.dispose();
  }

  void _handleOnboardingVersionChanged() {
    final userId = _currentUserId;
    if (!mounted || userId == null) return;
    if (ProfileService.isOnboardingCompletedInMemory(userId) &&
        (_needsOnboarding || _isLoading)) {
      setState(() {
        _needsOnboarding = false;
        _isLoading = false;
      });
    }
  }

  void _initAuth() {
    final currentSession = SupabaseService.client.auth.currentSession;
    _handleSessionUpdate(currentSession, isInitial: true);

    _authSubscription =
        SupabaseService.client.auth.onAuthStateChange.listen((data) {
      _handleAuthEvent(data.event, data.session);
    });
  }

  void _handleAuthEvent(AuthChangeEvent event, Session? session) {
    if (event == AuthChangeEvent.signedOut || session == null) {
      ProfileService.invalidateCache();
      DirectoryService.invalidateConnectionsCache();
      FeedService.clearCache();
      if (mounted) {
        setState(() {
          _session = null;
          _currentUserId = null;
          _needsOnboarding = false;
          _isPasswordRecovery = false;
          _isLoading = false;
        });
      }
      return;
    }

    // Reset link signed the user in: make them choose a new password first.
    if (event == AuthChangeEvent.passwordRecovery && mounted) {
      setState(() => _isPasswordRecovery = true);
    }

    // Only re-evaluate onboarding when user identity changes
    if (_currentUserId != session.user.id) {
      ProfileService.invalidateCache();
      DirectoryService.invalidateConnectionsCache();
      FeedService.clearCache();
      _handleSessionUpdate(session);
    } else {
      // Same user updated metadata or refreshed token: keep current navigation flow intact
      _session = session;
    }
  }

  Future<void> _handleSessionUpdate(Session? session,
      {bool isInitial = false}) async {
    if (session == null) {
      if (mounted) {
        setState(() {
          _session = null;
          _currentUserId = null;
          _needsOnboarding = false;
          _isLoading = false;
        });
      }
      return;
    }

    final userId = session.user.id;
    _session = session;
    _currentUserId = userId;

    if (ProfileService.isOnboardingCompletedInMemory(userId)) {
      if (mounted) {
        setState(() {
          _needsOnboarding = false;
          _isLoading = false;
        });
      }
      _backfillProfileIfNeeded(session.user);
      return;
    }

    if (mounted) {
      setState(() {
        _isLoading = true;
      });
    }

    // Ensure profile row exists with user name once per sign-in
    _backfillProfileIfNeeded(session.user);

    // Check whether onboarding should be shown for this user
    try {
      final needs = await _profileService.shouldShowOnboarding();
      if (mounted && _currentUserId == userId) {
        setState(() {
          _needsOnboarding = needs;
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted && _currentUserId == userId) {
        setState(() {
          _needsOnboarding = false;
          _isLoading = false;
        });
      }
    }
  }

  /// Ensures the profile row exists with user_id and links any pre-imported record
  Future<void> _backfillProfileIfNeeded(User user) async {
    try {
      final meta = user.userMetadata;
      final firstName = meta?['first_name']?.toString();
      final lastName = meta?['last_name']?.toString();
      final gradYear = meta?['grad_year'] != null
          ? int.tryParse(meta!['grad_year'].toString())
          : null;
      final age = meta?['age'] != null
          ? int.tryParse(meta!['age'].toString())
          : null;
      final phone = meta?['phone']?.toString();
      final sharePhone = meta?['share_phone_on_profile'] is bool
          ? meta!['share_phone_on_profile'] as bool
          : null;

      await AuthService().ensureProfileExists(
        userId: user.id,
        email: user.email,
        firstName: firstName,
        lastName: lastName,
        gradYear: gradYear,
        age: age,
        phone: phone,
        sharePhoneOnProfile: sharePhone,
      );
    } catch (_) {
      // Non-fatal — the profile will be fixed on next profile update
    }
  }

  void _onOnboardingCompleted() {
    if (mounted) {
      setState(() {
        _needsOnboarding = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        backgroundColor: AppColors.bg(context),
        body: Center(
          child: CircularProgressIndicator(
            color: AppColors.brand(context),
          ),
        ),
      );
    }

    if (_session != null) {
      if (_isPasswordRecovery) {
        return SetNewPasswordScreen(
          onDone: () => setState(() => _isPasswordRecovery = false),
        );
      }
      if (_needsOnboarding) {
        return OnboardingWizardScreen(
          initialEmail: _session?.user.email,
          initialPhone: _session?.user.userMetadata?['phone']?.toString(),
          onCompleted: _onOnboardingCompleted,
        );
      }
      return const HomeNavigationScreen(initialIndex: 0);
    }

    return const AuthScreen();
  }
}
