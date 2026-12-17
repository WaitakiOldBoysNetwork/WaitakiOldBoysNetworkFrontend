import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/connection.dart';
import '../../models/profile.dart';
import '../../services/auth_service.dart';
import '../../services/directory_service.dart';
import '../../services/profile_service.dart';
import '../../services/supabase_service.dart';
import '../../services/theme_service.dart';
import '../legal/legal_screens.dart';
import 'edit_profile_screen.dart';
import '../../core/constants/app_tokens.dart';

class ProfileScreen extends StatefulWidget {
  final String? userId;
  final Profile? initialProfile;
  final Connection? initialConnection;
  @visibleForTesting
  final String? currentUserIdOverride;
  @visibleForTesting
  final Future<void> Function(String connectionId)? onRemoveConnectionOverride;

  const ProfileScreen({
    super.key,
    this.userId,
    this.initialProfile,
    this.initialConnection,
    this.currentUserIdOverride,
    this.onRemoveConnectionOverride,
  });

  static String? formatOpenToHelping(String? raw) =>
      Profile.formatOpenToHelping(raw);

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _profileService = ProfileService();
  final _authService = AuthService();
  final _directoryService = DirectoryService();
  final _picker = ImagePicker();

  Profile? _profile;
  Connection? _connection;
  bool _isLoading = true;
  bool _isUploadingAvatar = false;
  bool _isUploadingBanner = false;
  bool _isConnecting = false;
  bool _isResponding = false;
  ConnectionStatus _connectionStatus = ConnectionStatus.none;

  String? get _effectiveCurrentUserId =>
      widget.currentUserIdOverride ?? SupabaseService.currentUserId;

  bool get _isSelf {
    final currentUserId = _effectiveCurrentUserId;
    if (widget.userId == null && widget.initialProfile == null) return true;
    final targetId = widget.userId ?? widget.initialProfile?.userId ?? widget.initialProfile?.id;
    return targetId != null && targetId == currentUserId;
  }

  @override
  void initState() {
    super.initState();
    if (widget.initialProfile != null) {
      _profile = widget.initialProfile;
      _isLoading = false;
    }
    if (widget.initialConnection != null) {
      _connection = widget.initialConnection;
      _connectionStatus = widget.initialConnection!.status;
    }
    _loadProfile();
  }

  @override
  void didUpdateWidget(covariant ProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialProfile != oldWidget.initialProfile ||
        widget.userId != oldWidget.userId ||
        widget.initialConnection != oldWidget.initialConnection) {
      if (widget.initialProfile != null) {
        _profile = widget.initialProfile;
        _isLoading = false;
      }
      if (widget.initialConnection != null) {
        _connection = widget.initialConnection;
        _connectionStatus = widget.initialConnection!.status;
      }
      _loadProfile();
    }
  }

  Future<void> _loadProfile() async {
    final targetId = widget.userId ?? widget.initialProfile?.userId ?? widget.initialProfile?.id;

    if (_isSelf || targetId == null) {
      try {
        final p = await _profileService.getCurrentProfile();
        if (mounted) {
          setState(() {
            _profile = p ?? _profile;
            _isLoading = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isLoading = false);
      }
    } else {
      try {
        final results = await Future.wait([
          _profileService.getProfileById(targetId),
          _directoryService.getMyConnections(),
        ]);

        final fetchedProfile = results[0] as Profile?;
        final conns = results[1] as Map<String, Connection>;

        if (mounted) {
          setState(() {
            if (fetchedProfile != null) {
              _profile = fetchedProfile;
            }
            final key = _profile?.userId ?? _profile?.id ?? targetId;
            final conn = conns[key] ?? conns[_profile?.id];
            if (conn != null) {
              _connection = conn;
              _connectionStatus = conn.status;
            } else if (conns.isNotEmpty) {
              _connection = null;
              _connectionStatus = ConnectionStatus.none;
            }
            _isLoading = false;
          });
        }
      } catch (_) {
        if (mounted) setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _handleConnect() async {
    final target = _profile;
    if (target == null) return;
    if (!target.isRegisteredAccount) {
      SnackbarHelper.showInfo(
        context,
        '${target.fullName} has not joined the app yet.',
      );
      return;
    }
    final targetId = target.userId!;

    setState(() => _isConnecting = true);
    try {
      await _directoryService.sendConnectionRequest(targetId);
      if (mounted) {
        setState(() {
          _connectionStatus = ConnectionStatus.pending;
          _connection = Connection(
            id: _connection?.id ?? '',
            requesterId: _effectiveCurrentUserId ?? '',
            recipientId: targetId,
            status: ConnectionStatus.pending,
          );
        });
        SnackbarHelper.showSuccess(
          context,
          'Connection request sent to ${target.fullName}!',
        );
      }
    } catch (e) {
      if (mounted) {
        if (DirectoryService.isDuplicateConnectionError(e)) {
          SnackbarHelper.showInfo(
            context,
            'Connection request already pending or sent.',
          );
          await _loadProfile();
        } else {
          SnackbarHelper.showError(
            context,
            'Could not send connection request right now. Please try again.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isConnecting = false);
    }
  }

  Future<void> _handleRespond(ConnectionStatus decision) async {
    final target = _profile;
    final conn = _connection;
    if (target == null || conn == null || conn.id.isEmpty) return;

    setState(() => _isResponding = true);
    try {
      await _directoryService.respondToConnectionRequest(
        connectionId: conn.id,
        status: decision,
      );
      if (!mounted) return;
      setState(() {
        _connectionStatus = decision;
        _connection = Connection(
          id: conn.id,
          requesterId: conn.requesterId,
          recipientId: conn.recipientId,
          status: decision,
          createdAt: conn.createdAt,
          updatedAt: DateTime.now(),
          requester: conn.requester,
          recipient: conn.recipient,
        );
      });
      SnackbarHelper.showSuccess(
        context,
        decision == ConnectionStatus.accepted
            ? 'You are now connected with ${target.fullName}!'
            : 'Invitation from ${target.fullName} ignored.',
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Could not update connection request. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isResponding = false);
    }
  }

  Future<void> _handleDisconnect({bool isCancelPending = false}) async {
    final target = _profile;
    final conn = _connection;
    if (target == null || conn == null || conn.id.isEmpty) return;

    if (!isCancelPending) {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: const Text('Remove connection?'),
          content: Text(
            'Are you sure you want to remove ${target.fullName} from your connections?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.crimson,
                foregroundColor: Colors.white,
              ),
              child: const Text('Remove'),
            ),
          ],
        ),
      );
      if (confirmed != true || !mounted) return;
    }

    setState(() => _isResponding = true);
    try {
      if (widget.onRemoveConnectionOverride != null) {
        await widget.onRemoveConnectionOverride!(conn.id);
      } else {
        await _directoryService.removeConnection(conn.id);
      }
      if (!mounted) return;
      setState(() {
        _connection = null;
        _connectionStatus = ConnectionStatus.none;
      });
      SnackbarHelper.showSuccess(
        context,
        isCancelPending
            ? 'Connection request cancelled.'
            : 'Removed ${target.fullName} from your connections.',
      );
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Could not update connection right now. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isResponding = false);
    }
  }

  Future<void> _pickAndUploadAvatar() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 800,
        maxHeight: 800,
        imageQuality: 85,
      );

      if (file == null) return;

      setState(() => _isUploadingAvatar = true);

      final bytes = await file.readAsBytes();
      final name = file.name;
      final ext = name.contains('.') ? name.split('.').last : 'jpg';

      final publicUrl = await _profileService.uploadAvatar(bytes, ext);

      if (mounted) {
        setState(() {
          if (_profile != null) {
            _profile = _profile!.copyWith(avatarUrl: publicUrl);
          }
        });
        SnackbarHelper.showSuccess(context, 'Avatar updated!');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorFormatter.friendlyMessage(
            e,
            fallback: 'Could not update profile photo. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingAvatar = false);
    }
  }

  Future<void> _pickAndUploadBanner() async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 600,
        imageQuality: 85,
      );

      if (file == null) return;

      setState(() => _isUploadingBanner = true);

      final bytes = await file.readAsBytes();
      final name = file.name;
      final ext = name.contains('.') ? name.split('.').last : 'jpg';

      final publicUrl = await _profileService.uploadBanner(bytes, ext);

      if (mounted) {
        setState(() {
          if (_profile != null) {
            _profile = _profile!.copyWith(bannerUrl: publicUrl);
          }
        });
        SnackbarHelper.showSuccess(context, 'Banner updated!');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorFormatter.friendlyMessage(
            e,
            fallback: 'Could not update banner image. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingBanner = false);
    }
  }

  Future<void> _handleRemoveBanner() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Remove Banner'),
        content: const Text(
          'Reset your banner back to the default Waitaki Boys\' heritage theme?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.crimson),
            child: const Text('Remove'),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isUploadingBanner = true);
    try {
      await _profileService.removeBanner();
      if (mounted) {
        setState(() {
          if (_profile != null) {
            _profile = _profile!.copyWith(bannerUrl: '');
          }
        });
        SnackbarHelper.showSuccess(context, 'Banner reset to default theme');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          ErrorFormatter.friendlyMessage(
            e,
            fallback: 'Could not reset banner image. Please try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUploadingBanner = false);
    }
  }

  void _showBannerOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.lg)),
      ),
      builder: (ctx) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: Icon(
                Icons.photo_library_outlined,
                color: AppColors.brand(ctx),
              ),
              title: const Text('Upload new banner photo'),
              onTap: () {
                Navigator.pop(ctx);
                _pickAndUploadBanner();
              },
            ),
            if (_profile?.bannerUrl != null && _profile!.bannerUrl!.isNotEmpty)
              ListTile(
                leading: Icon(
                  Icons.delete_outline,
                  color: AppColors.danger(ctx),
                ),
                title: Text(
                  'Remove banner photo',
                  style: TextStyle(color: AppColors.danger(ctx)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _handleRemoveBanner();
                },
              ),
            ListTile(
              leading: const Icon(Icons.close),
              title: const Text('Cancel'),
              onTap: () => Navigator.pop(ctx),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handleSignOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.crimson),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _authService.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading && _profile == null) {
      return Scaffold(
        backgroundColor: AppColors.bg(context),
        body: Center(
          child: CircularProgressIndicator(color: AppColors.brand(context)),
        ),
      );
    }

    final profile = _profile;
    final isSelf = _isSelf;
    final canGoBack = Navigator.canPop(context);
    final isMobile = Responsive.isMobile(context);
    final cardH = isMobile ? 12.0 : 16.0;
    final bannerHeight = isMobile ? 124.0 : 145.0;
    final avatarRadius = isMobile ? 38.0 : 46.0;
    final avatarOffsetY = isMobile ? -36.0 : -45.0;
    final detailsOffsetY = isMobile ? -18.0 : -25.0;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        leadingWidth: canGoBack ? 88 : null,
        titleSpacing: isMobile && canGoBack ? 4 : null,
        leading: canGoBack
            ? Tooltip(
                message: 'Back',
                child: TextButton.icon(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: const Icon(Icons.arrow_back, size: 18),
                  label: const Text(
                    'Back',
                    style: TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
              )
            : null,
        title: Text(
          isSelf ? 'My Profile' : (profile?.fullName ?? 'Old Boy Profile'),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: AppFontSize.headline),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        actions: [
          if (isSelf) ...[
            IconButton(
              icon: Icon(
                AppColors.isDark(context)
                    ? Icons.light_mode_outlined
                    : Icons.dark_mode_outlined,
              ),
              tooltip: AppColors.isDark(context)
                  ? 'Switch to light mode'
                  : 'Switch to dark mode',
              onPressed: () => ThemeService().toggleTheme(),
            ),
            Tooltip(
              message: 'Sign Out',
              child: TextButton.icon(
                onPressed: _handleSignOut,
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.logout_rounded, size: 18),
                label: const Text(
                  'Sign Out',
                  style: TextStyle(fontSize: AppFontSize.footnote, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            if (isMobile)
              PopupMenuButton<String>(
                tooltip: 'More Options',
                icon: const Icon(Icons.more_vert_rounded),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  side: BorderSide(color: AppColors.line(context)),
                ),
                onSelected: (val) {
                  if (val == 'text_size') {
                    ThemeService().cycleTextScale();
                  } else if (val == 'terms') {
                    TermsAndConditionsScreen.show(context);
                  } else if (val == 'privacy') {
                    PrivacyPolicyScreen.show(context);
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem<String>(
                    value: 'text_size',
                    height: 38,
                    child: Row(
                      children: [
                        Icon(
                          Icons.text_fields_rounded,
                          size: 17,
                          color: AppColors.subtext(ctx),
                        ),
                        const SizedBox(width: 10),
                        Flexible(
                          child: Text(
                            'Text Size: ${ThemeService().textScaleLabel}',
                            style: const TextStyle(fontSize: AppFontSize.footnote),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'terms',
                    height: 38,
                    child: Row(
                      children: [
                        Icon(
                          Icons.gavel_rounded,
                          size: 17,
                          color: AppColors.subtext(ctx),
                        ),
                        const SizedBox(width: 10),
                        const Flexible(
                          child: Text(
                            'Terms & Conditions',
                            style: TextStyle(fontSize: AppFontSize.footnote),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'privacy',
                    height: 38,
                    child: Row(
                      children: [
                        Icon(
                          Icons.privacy_tip_outlined,
                          size: 17,
                          color: AppColors.subtext(ctx),
                        ),
                        const SizedBox(width: 10),
                        const Flexible(
                          child: Text(
                            'Privacy Policy',
                            style: TextStyle(fontSize: AppFontSize.footnote),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
          ],
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: SingleChildScrollView(
            child: Column(
              children: [
                // Banner & Avatar Card
                Card(
                  margin: EdgeInsets.fromLTRB(cardH, 12, cardH, 8),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      // Navy & Gold / Custom Photo Banner
                      Container(
                        height: bannerHeight,
                        clipBehavior: Clip.antiAlias,
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            colors: [AppColors.navyDark, AppColors.navyPrimary],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            // Custom Banner Image if set
                            if (profile?.bannerUrl != null &&
                                profile!.bannerUrl!.isNotEmpty)
                              CachedNetworkImage(
                                imageUrl: profile.bannerUrl!,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => Container(
                                  color: AppColors.navyDark,
                                  child: const Center(
                                    child: SizedBox(
                                      width: 24,
                                      height: 24,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                errorWidget: (context, url, error) => Container(
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.navyDark,
                                        AppColors.navyPrimary,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                  ),
                                ),
                              ),

                            // Vignette overlay for contrast and depth
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withValues(alpha: 0.25),
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.35),
                                  ],
                                ),
                              ),
                            ),

                            // Waitaki Crest Watermark
                            if (profile?.bannerUrl == null ||
                                profile!.bannerUrl!.isEmpty)
                              Positioned(
                                right: 20,
                                top: 20,
                                child: Icon(
                                  Icons.school,
                                  size: 80,
                                  color: AppColors.goldAccent.withValues(
                                    alpha: 0.12,
                                  ),
                                ),
                              ),

                            // Edit Banner Button (for profile owner)
                            if (isSelf)
                              Positioned(
                                top: 12,
                                right: 12,
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    onTap: _isUploadingBanner
                                        ? null
                                        : _showBannerOptions,
                                    borderRadius: BorderRadius.circular(AppRadius.xl),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 6,
                                      ),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.55),
                                        borderRadius: BorderRadius.circular(AppRadius.xl),
                                        border: Border.all(
                                          color: Colors.white.withValues(
                                            alpha: 0.35,
                                          ),
                                          width: 1,
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          if (_isUploadingBanner)
                                            const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          else
                                            const Icon(
                                              Icons.camera_alt_outlined,
                                              size: 15,
                                              color: Colors.white,
                                            ),
                                          const SizedBox(width: 6),
                                          Text(
                                            (profile?.bannerUrl != null &&
                                                    profile!.bannerUrl!.isNotEmpty)
                                                ? 'Edit Banner'
                                                : 'Add Banner',
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: AppFontSize.caption,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),

                      // Avatar & Details
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                          isMobile ? 14 : 20,
                          0,
                          isMobile ? 14 : 20,
                          isMobile ? 16 : 20,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Transform.translate(
                              offset: Offset(0, avatarOffsetY),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  // Avatar
                                  Stack(
                                    children: [
                                      Container(
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(
                                            color: AppColors.card(context),
                                            width: 4,
                                          ),
                                        ),
                                        child: CircleAvatar(
                                          radius: avatarRadius,
                                          backgroundColor: AppColors.brand(context)
                                              .withValues(alpha: 0.12),
                                          backgroundImage:
                                              (profile?.avatarUrl != null &&
                                                  profile!
                                                      .avatarUrl!
                                                      .isNotEmpty)
                                              ? CachedNetworkImageProvider(
                                                  profile.avatarUrl!,
                                                )
                                              : null,
                                          child:
                                              (profile?.avatarUrl == null ||
                                                  profile!.avatarUrl!.isEmpty)
                                              ? Text(
                                                  profile?.initials ?? 'OB',
                                                  style: TextStyle(
                                                    fontSize: isMobile ? AppFontSize.title2 : AppFontSize.title1,
                                                    fontWeight: FontWeight.bold,
                                                    color: AppColors.brand(context),
                                                  ),
                                                )
                                              : null,
                                        ),
                                      ),
                                      if (isSelf)
                                        Positioned(
                                          bottom: 0,
                                          right: 0,
                                          child: Semantics(
                                            container: true,
                                            button: true,
                                            label: 'Change profile photo',
                                            onTap: _isUploadingAvatar
                                                ? null
                                                : _pickAndUploadAvatar,
                                            excludeSemantics: true,
                                            child: Tooltip(
                                              message: 'Change profile photo',
                                              child: Material(
                                                color: AppColors.navyPrimary,
                                                shape: StadiumBorder(
                                                  side: BorderSide(
                                                    color: AppColors.card(context),
                                                    width: 1.5,
                                                  ),
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: InkWell(
                                                  onTap: _isUploadingAvatar
                                                      ? null
                                                      : _pickAndUploadAvatar,
                                                  child: Padding(
                                                    padding:
                                                        const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 5,
                                                    ),
                                                    child: _isUploadingAvatar
                                                        ? const SizedBox(
                                                            width: 14,
                                                            height: 14,
                                                            child:
                                                                CircularProgressIndicator(
                                                              strokeWidth: 2,
                                                              color: Colors.white,
                                                            ),
                                                          )
                                                        : const Row(
                                                            mainAxisSize:
                                                                MainAxisSize.min,
                                                            children: [
                                                              Icon(
                                                                Icons.camera_alt,
                                                                size: 13,
                                                                color:
                                                                    Colors.white,
                                                              ),
                                                              SizedBox(width: 4),
                                                              Text(
                                                                'Photo',
                                                                style: TextStyle(
                                                                  color: Colors
                                                                      .white,
                                                                  fontSize: AppFontSize.caption2,
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w700,
                                                                ),
                                                              ),
                                                            ],
                                                          ),
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),

                                  // Action Button (Edit or Connect)
                                  const SizedBox(width: 12),
                                  Flexible(
                                    child: Align(
                                      alignment: Alignment.centerRight,
                                      child: isSelf
                                          ? OutlinedButton.icon(
                                              onPressed: () async {
                                                if (profile != null) {
                                                  final updated =
                                                      await Navigator.push(
                                                    context,
                                                    MaterialPageRoute(
                                                      builder: (_) =>
                                                          EditProfileScreen(
                                                        profile: profile,
                                                      ),
                                                    ),
                                                  );
                                                  if (updated == true) {
                                                    _loadProfile();
                                                  }
                                                }
                                              },
                                              icon: const Icon(
                                                Icons.edit_outlined,
                                                size: 16,
                                              ),
                                              label: const Text('Edit Profile'),
                                            )
                                          : _buildOtherUserActionButton(),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Name & Badges
                            Transform.translate(
                              offset: Offset(0, detailsOffsetY),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      Text(
                                        profile?.fullName ?? 'Old Boy',
                                        style: TextStyle(
                                          fontSize: AppFontSize.title2,
                                          fontWeight: FontWeight.w800,
                                          color: AppColors.heading(context),
                                        ),
                                      ),
                                      if (profile?.gradYear != null)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.goldAccent
                                                .withValues(alpha: 0.18),
                                            borderRadius: BorderRadius.circular(
                                              6,
                                            ),
                                            border: Border.all(
                                              color: AppColors.goldAccent
                                                  .withValues(alpha: 0.5),
                                            ),
                                          ),
                                          child: Text(
                                            DateFormatter.formatGradYear(
                                              profile?.gradYear,
                                            ),
                                            style: TextStyle(
                                              fontSize: AppFontSize.caption,
                                              fontWeight: FontWeight.w700,
                                              color: AppColors.isDark(context)
                                                  ? AppColors.goldAccent
                                                  : AppColors.goldDark,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  if (profile?.headline != null &&
                                      profile!.headline!.isNotEmpty) ...[
                                    const SizedBox(height: 6),
                                    Text(
                                      profile.headline!,
                                      style: TextStyle(
                                        fontSize: AppFontSize.body,
                                        color: AppColors.subtext(context),
                                        height: 1.35,
                                      ),
                                    ),
                                  ],
                                  if (profile?.city != null &&
                                      profile!.city!.isNotEmpty) ...[
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        Icon(
                                          Icons.location_on_outlined,
                                          size: 16,
                                          color: AppColors.muted(context),
                                        ),
                                        const SizedBox(width: 4),
                                        Expanded(
                                          child: Text(
                                            profile.city!,
                                            style: TextStyle(
                                              fontSize: AppFontSize.footnote,
                                              color: AppColors.muted(context),
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                // About / Bio Card
                if (profile?.bio != null && profile!.bio!.trim().isNotEmpty)
                  Card(
                    margin: EdgeInsets.symmetric(
                      horizontal: cardH,
                      vertical: 8,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.person_outline,
                                    color: AppColors.brand(context),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'About',
                                    style: TextStyle(
                                      fontSize: AppFontSize.headline,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.heading(context),
                                    ),
                                  ),
                                ],
                              ),
                              if (isSelf)
                                TextButton.icon(
                                  onPressed: () async {
                                    final updated = await Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => EditProfileScreen(
                                          profile: profile,
                                        ),
                                      ),
                                    );
                                    if (updated == true) _loadProfile();
                                  },
                                  style: TextButton.styleFrom(
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 4,
                                    ),
                                  ),
                                  icon: const Icon(
                                    Icons.edit_outlined,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    'Edit Bio',
                                    style: TextStyle(
                                      fontSize: AppFontSize.footnote,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            profile.bio!,
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              color: AppColors.body(context),
                              height: 1.55,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                else if (isSelf)
                  Card(
                    margin: EdgeInsets.symmetric(
                      horizontal: cardH,
                      vertical: 8,
                    ),
                    child: InkWell(
                      onTap: () async {
                        if (profile != null) {
                          final updated = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => EditProfileScreen(profile: profile),
                            ),
                          );
                          if (updated == true) _loadProfile();
                        }
                      },
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.brand(context).withValues(
                                  alpha: 0.12,
                                ),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                Icons.edit_note_rounded,
                                color: AppColors.brand(context),
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Add a bio to your profile',
                                    style: TextStyle(
                                      fontSize: AppFontSize.body,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.heading(context),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'Share your story, memories from WBHS, or what you\'re up to today.',
                                    style: TextStyle(
                                      fontSize: AppFontSize.footnote,
                                      color: AppColors.muted(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: AppColors.muted(context),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                // Details & School Info Card
                if (profile != null)
                  _buildProfileDetailsCard(profile, cardH, isSelf: isSelf),

                // Waitaki Heritage & Association Info Card
                Card(
                  margin: EdgeInsets.symmetric(
                    horizontal: cardH,
                    vertical: 8,
                  ),
                  child: Padding(
                    padding: EdgeInsets.all(isMobile ? 16 : 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Icon(
                              Icons.verified,
                              color: AppColors.goldAccent,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Waitaki Old Boys\' Association',
                                style: TextStyle(
                                  fontSize: AppFontSize.headline,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.heading(context),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Waitaki Boys\' High School (Oamaru, New Zealand) was established in 1883. '
                          'As an Old Boy, you are connected to a worldwide fellowship of leaders, athletes, academics, and innovators.',
                          style: TextStyle(
                            fontSize: AppFontSize.callout,
                            color: AppColors.subtext(context),
                            height: 1.45,
                          ),
                        ),
                        const SizedBox(height: 14),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.brand(context).withValues(
                              alpha: 0.12,
                            ),
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                          ),
                          child: Text(
                            'Motto: Quanti Est Sapere ("How great it is to be wise")',
                            style: TextStyle(
                              fontSize: AppFontSize.caption,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand(context),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1),
                        const SizedBox(height: 12),
                        const LegalLinksFooter(
                          textAlign: TextAlign.start,
                          showPrefixText: false,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProfileDetailsCard(
    Profile p,
    double cardH, {
    required bool isSelf,
  }) {
    final items = <Widget>[];
    final mentoringText = ProfileScreen.formatOpenToHelping(p.openToHelping);

    if (p.house != null && p.house!.trim().isNotEmpty) {
      items.add(_buildInfoRow(Icons.shield_outlined, 'House', p.house!));
    }
    if (isSelf && p.age != null) {
      items.add(
        _buildInfoRow(
          Icons.cake_outlined,
          'Age',
          '${p.age} years old',
          visibilityTag: 'Only visible to you',
        ),
      );
    }
    if (p.industry != null && p.industry!.trim().isNotEmpty) {
      items.add(_buildInfoRow(Icons.business_center_outlined, 'Industry', p.industry!));
    }
    if (p.company != null && p.company!.trim().isNotEmpty) {
      items.add(_buildInfoRow(Icons.apartment_outlined, 'Company', p.company!));
    }
    if (mentoringText != null) {
      items.add(
        _buildInfoRow(
          Icons.volunteer_activism_outlined,
          'Mentoring & Support',
          mentoringText,
        ),
      );
    }
    if (p.lookingFor != null && p.lookingFor!.trim().isNotEmpty) {
      items.add(_buildInfoRow(Icons.search_outlined, 'Looking For', p.lookingFor!));
    }
    if ((isSelf || p.canShareEmail) &&
        p.email != null &&
        p.email!.trim().isNotEmpty) {
      items.add(
        _buildInfoRow(
          Icons.email_outlined,
          'Email',
          p.email!,
          visibilityTag: isSelf
              ? (p.canShareEmail
                  ? 'Visible to Old Boys'
                  : 'Private — only visible to you')
              : null,
        ),
      );
    }
    if ((isSelf || p.canSharePhone) &&
        p.phone != null &&
        p.phone!.trim().isNotEmpty) {
      items.add(
        _buildInfoRow(
          Icons.phone_outlined,
          'Phone',
          p.phone!,
          visibilityTag: isSelf
              ? (p.canSharePhone
                  ? 'Visible to Old Boys'
                  : 'Private — only visible to you')
              : null,
        ),
      );
    }

    if (items.isEmpty) return const SizedBox.shrink();

    return Card(
      margin: EdgeInsets.symmetric(horizontal: cardH, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Profile Information',
              style: TextStyle(
                fontSize: AppFontSize.headline,
                fontWeight: FontWeight.bold,
                color: AppColors.heading(context),
              ),
            ),
            const SizedBox(height: 16),
            ...items,
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    String? visibilityTag,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppColors.brand(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: AppFontSize.caption,
                        fontWeight: FontWeight.w600,
                        color: AppColors.muted(context),
                      ),
                    ),
                    if (visibilityTag != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.cardMuted(context),
                          borderRadius: BorderRadius.circular(AppRadius.md),
                          border: Border.all(color: AppColors.line(context)),
                        ),
                        child: Text(
                          visibilityTag,
                          style: TextStyle(
                            fontSize: AppFontSize.caption2,
                            fontWeight: FontWeight.w600,
                            color: AppColors.subtext(context),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: AppFontSize.callout,
                    fontWeight: FontWeight.w500,
                    color: AppColors.heading(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherUserActionButton() {
    final profile = _profile;
    if (profile != null && !profile.isRegisteredAccount) {
      return Tooltip(
        message: 'This Old Boy has not created an account yet',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cardMuted(context),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.line(context)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.person_outline,
                size: 16,
                color: AppColors.subtext(context),
              ),
              const SizedBox(width: 6),
              Text(
                'Not yet joined',
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtext(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    switch (_connectionStatus) {
      case ConnectionStatus.accepted:
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.success.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border:
                    Border.all(color: AppColors.success.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(Icons.check, size: 16, color: AppColors.success),
                  SizedBox(width: 6),
                  Text(
                    'Connected',
                    style: TextStyle(
                      fontSize: AppFontSize.footnote,
                      fontWeight: FontWeight.bold,
                      color: AppColors.success,
                    ),
                  ),
                ],
              ),
            ),
            if (_connection != null && _connection!.id.isNotEmpty)
              OutlinedButton.icon(
                onPressed: _isResponding
                    ? null
                    : () => _handleDisconnect(isCancelPending: false),
                icon: const Icon(Icons.person_remove_outlined, size: 16),
                label: const Text('Disconnect'),
              ),
          ],
        );

      case ConnectionStatus.pending:
        final isIncoming =
            _connection?.isIncomingFor(_effectiveCurrentUserId) ?? false;
        if (isIncoming) {
          return Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton(
                onPressed: _isResponding
                    ? null
                    : () => _handleRespond(ConnectionStatus.rejected),
                child: const Text('Ignore'),
              ),
              ElevatedButton(
                onPressed: _isResponding
                    ? null
                    : () => _handleRespond(ConnectionStatus.accepted),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                child: _isResponding
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Accept'),
              ),
            ],
          );
        }

        return Wrap(
          spacing: 8,
          runSpacing: 8,
          alignment: WrapAlignment.end,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.warning.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border:
                    Border.all(color: AppColors.warning.withValues(alpha: 0.4)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: const [
                  Icon(
                    Icons.access_time_rounded,
                    size: 16,
                    color: AppColors.warning,
                  ),
                  SizedBox(width: 6),
                  Text(
                    'Request Sent',
                    style: TextStyle(
                      fontSize: AppFontSize.footnote,
                      fontWeight: FontWeight.bold,
                      color: AppColors.warning,
                    ),
                  ),
                ],
              ),
            ),
            if (_connection != null && _connection!.id.isNotEmpty)
              TextButton(
                onPressed: _isResponding
                    ? null
                    : () => _handleDisconnect(isCancelPending: true),
                child: const Text('Cancel'),
              ),
          ],
        );

      case ConnectionStatus.rejected:
      case ConnectionStatus.none:
        return ElevatedButton.icon(
          onPressed: _isConnecting ? null : _handleConnect,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.navyPrimary,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          ),
          icon: _isConnecting
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.person_add_alt_1_rounded, size: 16),
          label: const Text('Connect'),
        );
    }
  }
}
