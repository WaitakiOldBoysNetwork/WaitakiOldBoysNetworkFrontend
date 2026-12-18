import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/responsive.dart';
import '../../../core/utils/snackbar_helper.dart';
import '../../../models/profile.dart';
import '../../../services/feed_service.dart';
import '../../../services/profile_service.dart';
import 'post_composer_helpers.dart';
import '../../../core/constants/app_tokens.dart';

export 'post_composer_helpers.dart' show PostComposerPreset;

class CreatePostDialog extends StatefulWidget {
  final PostComposerPreset preset;

  /// Full-screen page layout for phones; tablet and desktop get a centered dialog.
  final bool fullScreen;

  const CreatePostDialog({
    super.key,
    this.preset = PostComposerPreset.standard,
    this.fullScreen = false,
  });

  static Future<bool?> show(
    BuildContext context, {
    PostComposerPreset preset = PostComposerPreset.standard,
  }) {
    if (Responsive.isMobile(context)) {
      return Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (_) => CreatePostDialog(preset: preset, fullScreen: true),
          fullscreenDialog: true,
        ),
      );
    }
    return showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (_) => CreatePostDialog(preset: preset),
    );
  }

  @override
  State<CreatePostDialog> createState() => _CreatePostDialogState();
}

class _CreatePostDialogState extends State<CreatePostDialog> {
  final _feedService = FeedService();
  final _profileService = ProfileService();
  final _contentController = TextEditingController();
  final _eventDateController = TextEditingController();
  final _eventLocationController = TextEditingController();
  final _picker = ImagePicker();

  late final String _initialContent;
  Profile? _currentProfile;
  Uint8List? _selectedImageBytes;
  String? _selectedImageExt;
  bool _isPosting = false;
  bool _showReunionFields = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _initialContent = PostComposerHelpers.initialContentForPreset(widget.preset);
    if (_initialContent.isNotEmpty) {
      _contentController.text = _initialContent;
    }
    _showReunionFields = widget.preset == PostComposerPreset.reunion;
    _contentController.addListener(_handleDraftChanged);
    _eventDateController.addListener(_handleDraftChanged);
    _eventLocationController.addListener(_handleDraftChanged);
    _loadProfile();

    if (widget.preset == PostComposerPreset.photo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _pickImage(silentOnUnavailable: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _contentController.removeListener(_handleDraftChanged);
    _eventDateController.removeListener(_handleDraftChanged);
    _eventLocationController.removeListener(_handleDraftChanged);
    _contentController.dispose();
    _eventDateController.dispose();
    _eventLocationController.dispose();
    super.dispose();
  }

  void _handleDraftChanged() {
    if (!mounted) return;
    if (_errorMessage != null) {
      setState(() => _errorMessage = null);
    } else {
      setState(() {});
    }
  }

  bool get _hasUnsavedChanges =>
      _contentController.text.trim() != _initialContent ||
      _selectedImageBytes != null ||
      _eventDateController.text.trim().isNotEmpty ||
      _eventLocationController.text.trim().isNotEmpty;

  bool get _isReunionActive => PostComposerHelpers.containsHashtag(
        _contentController.text,
        PostComposerHelpers.reunionTag,
      );

  Future<void> _requestClose() async {
    if (_isPosting) return;
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop(false);
      return;
    }
    final discard = await PostComposerHelpers.confirmDiscardDraft(context);
    if (discard && mounted) {
      Navigator.of(context).pop(false);
    }
  }

  Future<void> _loadProfile() async {
    final p = await _profileService.getCurrentProfile();
    if (mounted) {
      setState(() => _currentProfile = p);
    }
  }

  Future<void> _pickImage({bool silentOnUnavailable = false}) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1080,
        imageQuality: 85,
      );

      if (file != null) {
        final bytes = await file.readAsBytes();
        final name = file.name;
        final ext = name.contains('.') ? name.split('.').last : 'jpg';

        if (mounted) {
          setState(() {
            _selectedImageBytes = bytes;
            _selectedImageExt = ext;
            _errorMessage = null;
          });
        }
      }
    } catch (e) {
      if (!mounted) return;
      if (silentOnUnavailable &&
          (e is MissingPluginException || e is UnimplementedError)) {
        return;
      }
      setState(() {
        _errorMessage = 'Could not load photo. Please try choosing another image.';
      });
    }
  }

  void _removeImage() {
    setState(() {
      _selectedImageBytes = null;
      _selectedImageExt = null;
      _errorMessage = null;
    });
  }

  void _toggleReunionTag() {
    final nextText = PostComposerHelpers.toggleHashtagText(
      _contentController.text,
      PostComposerHelpers.reunionTag,
    );
    _contentController.value = TextEditingValue(
      text: nextText,
      selection: TextSelection.collapsed(offset: nextText.length),
    );
    setState(() {
      _showReunionFields = PostComposerHelpers.containsHashtag(
            nextText,
            PostComposerHelpers.reunionTag,
          ) ||
          _eventDateController.text.trim().isNotEmpty ||
          _eventLocationController.text.trim().isNotEmpty;
      _errorMessage = null;
    });
  }

  Future<void> _handlePublish() async {
    final finalContent = PostComposerHelpers.buildFinalPostContent(
      content: _contentController.text,
      eventDate: _eventDateController.text,
      eventLocation: _eventLocationController.text,
    );

    if (finalContent.isEmpty && _selectedImageBytes == null) {
      setState(() {
        _errorMessage = 'Please write something or attach a photo before publishing.';
      });
      return;
    }

    setState(() {
      _isPosting = true;
      _errorMessage = null;
    });

    try {
      await _feedService.createPost(
        content: finalContent,
        imageBytes: _selectedImageBytes,
        imageExt: _selectedImageExt,
      );

      if (mounted) {
        Navigator.of(context).pop(true);
        SnackbarHelper.showSuccess(
          context,
          'Post shared with Old Boys network!',
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage =
              'Could not publish your post right now. Please check your connection and try again.';
        });
      }
    } finally {
      if (mounted) setState(() => _isPosting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges && !_isPosting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _requestClose();
        }
      },
      child: widget.fullScreen ? _buildScreen(context) : _buildDialog(context),
    );
  }

  Widget _buildDialog(BuildContext context) {
    final profile = _currentProfile;
    final isDark = AppColors.isDark(context);
    final reunionActive = _isReunionActive;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final horizontalPadding = screenWidth < 480 ? 12.0 : 20.0;

    return Dialog(
      insetPadding: EdgeInsets.symmetric(
        horizontal: screenWidth < 480 ? 12 : 20,
        vertical: 24,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      elevation: 8,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(horizontalPadding),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Bar
              Row(
                children: [
                  Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.brand(context),
                    size: 24,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      PostComposerHelpers.titleForPreset(widget.preset),
                      style: TextStyle(
                        fontSize: AppFontSize.headline,
                        fontWeight: FontWeight.w700,
                        color: AppColors.heading(context),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: _isPosting ? null : _requestClose,
                    tooltip: 'Close',
                  ),
                ],
              ),
              const Divider(height: 24),

              if (_errorMessage != null)
                ComposerErrorBanner(
                  message: _errorMessage!,
                  onDismiss: () => setState(() => _errorMessage = null),
                ),

              // Author Header
              Row(
                children: [
                  CircleAvatar(
                    radius: 20,
                    backgroundColor:
                        AppColors.brand(context).withValues(alpha: 0.12),
                    backgroundImage: (profile?.avatarUrl != null &&
                            profile!.avatarUrl!.isNotEmpty)
                        ? CachedNetworkImageProvider(profile.avatarUrl!)
                        : null,
                    child: (profile?.avatarUrl == null ||
                            profile!.avatarUrl!.isEmpty)
                        ? Text(
                            profile?.initials ?? 'OB',
                            style: TextStyle(
                              fontSize: AppFontSize.caption,
                              fontWeight: FontWeight.bold,
                              color: AppColors.brand(context),
                            ),
                          )
                        : null,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          profile?.fullName ?? 'Waitakian',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: AppFontSize.body,
                            color: AppColors.heading(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cardMuted(context),
                            borderRadius: BorderRadius.circular(AppRadius.md),
                            border: Border.all(color: AppColors.line(context)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.public,
                                size: 12,
                                color: AppColors.subtext(context),
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  'Visible to all Old Boys',
                                  style: TextStyle(
                                    fontSize: AppFontSize.caption2,
                                    color: AppColors.subtext(context),
                                    fontWeight: FontWeight.w500,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Optional Reunion / Event metadata fields
              if (_showReunionFields) ...[
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    SizedBox(
                      width: screenWidth < 520 ? double.infinity : 240,
                      child: TextField(
                        controller: _eventDateController,
                        decoration: const InputDecoration(
                          labelText: 'Event date or time (optional)',
                          hintText: 'e.g. Oct 24, 6:00 PM',
                          prefixIcon: Icon(Icons.calendar_today_outlined, size: 16),
                          isDense: true,
                        ),
                      ),
                    ),
                    SizedBox(
                      width: screenWidth < 520 ? double.infinity : 260,
                      child: TextField(
                        controller: _eventLocationController,
                        decoration: const InputDecoration(
                          labelText: 'Venue or city (optional)',
                          hintText: 'e.g. Oamaru / Waitaki Hall',
                          prefixIcon: Icon(Icons.location_on_outlined, size: 16),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
              ],

              // Content Editor
              TextField(
                controller: _contentController,
                maxLines: 6,
                minLines: 4,
                autofocus: true,
                style: const TextStyle(fontSize: AppFontSize.body, height: 1.5),
                decoration: InputDecoration(
                  hintText: PostComposerHelpers.hintTextForPreset(widget.preset),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  filled: false,
                  contentPadding: EdgeInsets.zero,
                ),
              ),

              // Image Preview if picked
              if (_selectedImageBytes != null) ...[
                const SizedBox(height: 12),
                Stack(
                  alignment: Alignment.topRight,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(AppRadius.md),
                      child: Container(
                        constraints: const BoxConstraints(maxHeight: 220),
                        width: double.infinity,
                        child: Image.memory(
                          _selectedImageBytes!,
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Semantics(
                        container: true,
                        button: true,
                        label: 'Remove attached photo',
                        excludeSemantics: true,
                        onTap: _removeImage,
                        child: Material(
                          color: Colors.black.withValues(alpha: 0.65),
                          shape: const CircleBorder(),
                          child: IconButton(
                            tooltip: 'Remove attached photo',
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            padding: EdgeInsets.zero,
                            icon: const Icon(
                              Icons.close,
                              size: 16,
                              color: Colors.white,
                            ),
                            onPressed: _removeImage,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],

              const SizedBox(height: 16),
              const Divider(height: 1),
              const SizedBox(height: 14),

              // Bottom Actions (Wrap prevents horizontal clipping on narrow dialogs)
              Wrap(
                spacing: 8,
                runSpacing: 10,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _isPosting ? null : () => _pickImage(),
                        icon: const Icon(Icons.image_outlined, size: 18),
                        label: const Text('Add Photo'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 9,
                          ),
                        ),
                      ),
                      TextButton.icon(
                        onPressed: _isPosting ? null : _toggleReunionTag,
                        style: TextButton.styleFrom(
                          backgroundColor: reunionActive
                              ? AppColors.goldAccent.withValues(
                                  alpha: isDark ? 0.2 : 0.14,
                                )
                              : null,
                        ),
                        icon: Icon(
                          reunionActive
                              ? Icons.event_available
                              : Icons.event_outlined,
                          size: 18,
                          color: isDark
                              ? AppColors.goldAccent
                              : AppColors.goldDark,
                        ),
                        label: Text(
                          'Reunion',
                          style: TextStyle(
                            fontWeight:
                                reunionActive ? FontWeight.w700 : null,
                            color: isDark
                                ? AppColors.goldAccent
                                : AppColors.goldDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      TextButton(
                        onPressed: _isPosting ? null : _requestClose,
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton(
                        onPressed: _isPosting ? null : _handlePublish,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.navyPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 12,
                          ),
                        ),
                        child: _isPosting
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text(
                                'Publish Post',
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildScreen(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final reunionActive = _isReunionActive;

    return Scaffold(
      backgroundColor: AppColors.card(context),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          tooltip: 'Close',
          onPressed: _isPosting ? null : _requestClose,
        ),
        title: Text(
          widget.preset == PostComposerPreset.standard
              ? 'Create Post'
              : PostComposerHelpers.titleForPreset(widget.preset),
          style: const TextStyle(fontSize: AppFontSize.headline, fontWeight: FontWeight.bold),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ElevatedButton(
              onPressed: _isPosting ? null : _handlePublish,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.navyPrimary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 8,
                ),
              ),
              child: _isPosting
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Post',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (_errorMessage != null)
                        ComposerErrorBanner(
                          message: _errorMessage!,
                          onDismiss: () => setState(() => _errorMessage = null),
                        ),

                      // User Info
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor: AppColors.brand(context).withValues(
                              alpha: 0.12,
                            ),
                            backgroundImage:
                                (_currentProfile?.avatarUrl != null &&
                                    _currentProfile!.avatarUrl!.isNotEmpty)
                                ? CachedNetworkImageProvider(
                                    _currentProfile!.avatarUrl!,
                                  )
                                : null,
                            child:
                                (_currentProfile?.avatarUrl == null ||
                                    _currentProfile!.avatarUrl!.isEmpty)
                                ? Text(
                                    _currentProfile?.initials ?? 'OB',
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.brand(context),
                                    ),
                                  )
                                : null,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  _currentProfile?.fullName ?? 'Old Boy',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: AppFontSize.body,
                                    color: AppColors.heading(context),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Row(
                                  children: [
                                    Icon(
                                      Icons.public,
                                      size: 13,
                                      color: AppColors.muted(context),
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: Text(
                                        'Shared to Waitaki Old Boys Network',
                                        style: TextStyle(
                                          fontSize: AppFontSize.caption,
                                          color: AppColors.muted(context),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),

                      // Optional Reunion / Event metadata fields
                      if (_showReunionFields) ...[
                        TextField(
                          controller: _eventDateController,
                          decoration: const InputDecoration(
                            labelText: 'Event date or time (optional)',
                            hintText: 'e.g. Oct 24, 6:00 PM',
                            prefixIcon: Icon(
                              Icons.calendar_today_outlined,
                              size: 16,
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _eventLocationController,
                          decoration: const InputDecoration(
                            labelText: 'Venue or city (optional)',
                            hintText: 'e.g. Oamaru / Waitaki Hall',
                            prefixIcon: Icon(
                              Icons.location_on_outlined,
                              size: 16,
                            ),
                            isDense: true,
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],

                      // Text Field
                      TextField(
                        controller: _contentController,
                        maxLines: null,
                        minLines: 6,
                        keyboardType: TextInputType.multiline,
                        textCapitalization: TextCapitalization.sentences,
                        style: TextStyle(
                          fontSize: AppFontSize.headline,
                          height: 1.5,
                          color: AppColors.body(context),
                        ),
                        decoration: InputDecoration(
                          hintText: widget.preset == PostComposerPreset.standard
                              ? 'Share an update, reunion news, or career milestone...'
                              : PostComposerHelpers.hintTextForPreset(
                                  widget.preset,
                                ),
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          filled: false,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Selected Image Preview
                      if (_selectedImageBytes != null) ...[
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              child: Image.memory(
                                _selectedImageBytes!,
                                width: double.infinity,
                                height: 260,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Semantics(
                                container: true,
                                button: true,
                                label: 'Remove attached photo',
                                excludeSemantics: true,
                                onTap: _removeImage,
                                child: Material(
                                  color: Colors.black54,
                                  shape: const CircleBorder(),
                                  child: IconButton(
                                    tooltip: 'Remove attached photo',
                                    constraints: const BoxConstraints(
                                      minWidth: 40,
                                      minHeight: 40,
                                    ),
                                    padding: EdgeInsets.zero,
                                    onPressed: _removeImage,
                                    icon: const Icon(
                                      Icons.close,
                                      size: 18,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              ),

              // Bottom Media Bar
              SafeArea(
                top: false,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.card(context),
                    border: Border(
                      top: BorderSide(color: AppColors.line(context)),
                    ),
                  ),
                  child: Row(
                    children: [
                      IconButton.outlined(
                        onPressed: _isPosting ? null : () => _pickImage(),
                        icon: Icon(
                          Icons.image_outlined,
                          color: AppColors.brand(context),
                        ),
                        tooltip: 'Attach Image',
                      ),
                      const SizedBox(width: 8),
                      ActionChip(
                        backgroundColor: reunionActive
                            ? AppColors.goldAccent.withValues(
                                alpha: isDark ? 0.22 : 0.16,
                              )
                            : null,
                        avatar: Icon(
                          reunionActive
                              ? Icons.event_available
                              : Icons.event_outlined,
                          size: 16,
                          color: isDark
                              ? AppColors.goldAccent
                              : AppColors.goldDark,
                        ),
                        label: const Text('#Reunion2026'),
                        onPressed: _isPosting ? null : _toggleReunionTag,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _selectedImageBytes != null
                              ? '1 Image attached'
                              : 'Add photo',
                          style: TextStyle(
                            fontSize: AppFontSize.footnote,
                            color: AppColors.subtext(context),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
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
