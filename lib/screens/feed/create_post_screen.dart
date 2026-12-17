import 'dart:typed_data';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/profile.dart';
import '../../services/feed_service.dart';
import '../../services/profile_service.dart';
import 'widgets/post_composer_helpers.dart';
import '../../core/constants/app_tokens.dart';

class CreatePostScreen extends StatefulWidget {
  final PostComposerPreset preset;

  const CreatePostScreen({
    super.key,
    this.preset = PostComposerPreset.standard,
  });

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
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
      setState(() {
        _currentProfile = p;
      });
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
    final isDark = AppColors.isDark(context);
    final reunionActive = _isReunionActive;

    return PopScope(
      canPop: !_hasUnsavedChanges && !_isPosting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _requestClose();
        }
      },
      child: Scaffold(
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
      ),
    );
  }
}
