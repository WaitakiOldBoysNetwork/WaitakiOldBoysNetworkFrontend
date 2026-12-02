import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/profile.dart';
import '../../services/profile_service.dart';
import '../auth/auth_gate.dart';

class EditProfileScreen extends StatefulWidget {
  final Profile profile;

  const EditProfileScreen({super.key, required this.profile});

  static const List<String> validHouses = [
    'Don',
    'Founders',
    'Forrester',
    'Lee',
    'Harkness',
    'Milner',
    'Sutherland',
  ];

  static String? validateGradYear(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final val = int.tryParse(value.trim());
    if (val == null || val < 1920 || val > 2035) {
      return 'Enter a year between 1920 and 2035';
    }
    return null;
  }

  static String? validateHouse(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final normalized =
        value.trim().toLowerCase().replaceAll(RegExp(r'\s+house$'), '');
    final matched = validHouses.any((h) => h.toLowerCase() == normalized);
    if (!matched) {
      return 'Choose a Waitaki house: Don, Founders, Forrester, Lee, Harkness, Milner, or Sutherland';
    }
    return null;
  }

  static String normalizeHouse(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return '';
    final stripped = trimmed.toLowerCase().replaceAll(RegExp(r'\s+house$'), '');
    for (final house in validHouses) {
      if (house.toLowerCase() == stripped) return house;
    }
    return trimmed;
  }

  static String? validateAge(String? value) {
    if (value == null || value.trim().isEmpty) return null;
    final val = int.tryParse(value.trim());
    if (val == null || val < 13 || val > 100) {
      return 'Enter an age between 13 and 100';
    }
    return null;
  }

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _profileService = ProfileService();
  final _picker = ImagePicker();
  final _formKey = GlobalKey<FormState>();
  final _industryFocusNode = FocusNode();

  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _ageController;
  late TextEditingController _headlineController;
  late TextEditingController _cityController;
  late TextEditingController _gradYearController;
  late TextEditingController _bioController;
  late TextEditingController _houseController;
  late TextEditingController _industryController;
  late TextEditingController _companyController;
  late TextEditingController _openToHelpingController;
  late TextEditingController _lookingForController;

  late final String _initialFirstName;
  late final String _initialLastName;
  late final String _initialPhone;
  late final String _initialAge;
  late final String _initialHeadline;
  late final String _initialCity;
  late final String _initialGradYear;
  late final String _initialBio;
  late final String _initialHouse;
  late final String _initialIndustry;
  late final String _initialCompany;
  late final String _initialOpenToHelping;
  late final String _initialLookingFor;
  late String _initialBannerUrl;
  late final bool _initialSharePhone;
  late final bool _initialShareEmail;

  String? _bannerUrl;
  bool _sharePhoneOnProfile = false;
  bool _shareEmailOnProfile = false;
  bool _showCustomIndustryPrompt = false;
  bool _isSaving = false;
  bool _isUploadingBanner = false;
  bool _isDeleting = false;

  static const List<Map<String, String>> _wbhsHouses = [
    {'name': 'Don', 'color': 'Green'},
    {'name': 'Founders', 'color': 'Grey'},
    {'name': 'Forrester', 'color': 'Blue'},
    {'name': 'Lee', 'color': 'Yellow'},
    {'name': 'Harkness', 'color': 'Cyan'},
    {'name': 'Milner', 'color': 'Maroon'},
    {'name': 'Sutherland', 'color': 'White'},
  ];

  static const List<String> _commonIndustries = [
    'Student / High School',
    'University / Tertiary Student',
    'Agriculture & Farming',
    'Technology & Software',
    'Engineering & Construction',
    'Legal & Professional Services',
    'Banking, Finance & Investment',
    'Healthcare & Medicine',
    'Education & Academia',
    'Trades & Manufacturing',
    'Government & Public Sector',
    'Sports, Fitness & Recreation',
    'Arts, Media & Design',
    'Retail, Hospitality & Tourism',
    'Retired',
    'Other',
  ];

  List<TextEditingController> get _allControllers => [
        _firstNameController,
        _lastNameController,
        _phoneController,
        _ageController,
        _headlineController,
        _cityController,
        _gradYearController,
        _bioController,
        _houseController,
        _industryController,
        _companyController,
        _openToHelpingController,
        _lookingForController,
      ];

  @override
  void initState() {
    super.initState();
    _initialFirstName = (widget.profile.firstName ?? '').trim();
    _initialLastName = (widget.profile.lastName ?? '').trim();
    _initialPhone = (widget.profile.phone ?? '').trim();
    _initialAge = widget.profile.age != null ? widget.profile.age.toString() : '';
    _initialHeadline = (widget.profile.headline ?? '').trim();
    _initialCity = (widget.profile.city ?? '').trim();
    _initialGradYear =
        widget.profile.gradYear != null ? widget.profile.gradYear.toString() : '';
    _initialBio = (widget.profile.bio ?? '').trim();
    _initialHouse = (widget.profile.house ?? '').trim();
    _initialIndustry = (widget.profile.industry ?? '').trim();
    _initialCompany = (widget.profile.company ?? '').trim();
    _initialOpenToHelping =
        Profile.formatOpenToHelping(widget.profile.openToHelping) ?? '';
    _initialLookingFor = (widget.profile.lookingFor ?? '').trim();
    _initialBannerUrl = (widget.profile.bannerUrl ?? '').trim();
    _initialSharePhone = widget.profile.canSharePhone;
    _initialShareEmail = widget.profile.canShareEmail;

    _firstNameController = TextEditingController(text: widget.profile.firstName ?? '');
    _lastNameController = TextEditingController(text: widget.profile.lastName ?? '');
    _phoneController = TextEditingController(text: widget.profile.phone ?? '');
    _ageController = TextEditingController(text: _initialAge);
    _headlineController = TextEditingController(text: widget.profile.headline ?? '');
    _cityController = TextEditingController(text: widget.profile.city ?? '');
    _gradYearController = TextEditingController(text: _initialGradYear);
    _bioController = TextEditingController(text: widget.profile.bio ?? '');
    _houseController = TextEditingController(text: widget.profile.house ?? '');
    _industryController = TextEditingController(text: widget.profile.industry ?? '');
    _companyController = TextEditingController(text: widget.profile.company ?? '');
    _openToHelpingController = TextEditingController(text: _initialOpenToHelping);
    _lookingForController = TextEditingController(text: widget.profile.lookingFor ?? '');
    _bannerUrl = widget.profile.bannerUrl;
    _sharePhoneOnProfile = _initialSharePhone;
    _shareEmailOnProfile = _initialShareEmail;

    for (final c in _allControllers) {
      c.addListener(_onDraftChanged);
    }
  }

  @override
  void dispose() {
    for (final c in _allControllers) {
      c.removeListener(_onDraftChanged);
      c.dispose();
    }
    _industryFocusNode.dispose();
    super.dispose();
  }

  void _onDraftChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasUnsavedChanges =>
      _firstNameController.text.trim() != _initialFirstName ||
      _lastNameController.text.trim() != _initialLastName ||
      _phoneController.text.trim() != _initialPhone ||
      _ageController.text.trim() != _initialAge ||
      _headlineController.text.trim() != _initialHeadline ||
      _cityController.text.trim() != _initialCity ||
      _gradYearController.text.trim() != _initialGradYear ||
      _bioController.text.trim() != _initialBio ||
      _houseController.text.trim() != _initialHouse ||
      _industryController.text.trim() != _initialIndustry ||
      _companyController.text.trim() != _initialCompany ||
      _openToHelpingController.text.trim() != _initialOpenToHelping ||
      _lookingForController.text.trim() != _initialLookingFor ||
      (_bannerUrl ?? '').trim() != _initialBannerUrl ||
      _sharePhoneOnProfile != _initialSharePhone ||
      _shareEmailOnProfile != _initialShareEmail;

  Future<void> _requestClose() async {
    if (_isSaving || _isDeleting) return;
    if (!_hasUnsavedChanges) {
      Navigator.of(context).pop(false);
      return;
    }

    final discard = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Discard unsaved changes?'),
        content: const Text(
          'You have unsaved edits on your profile. Discard them and go back?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Keep editing'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
            ),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (discard == true && mounted) {
      Navigator.of(context).pop(false);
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
          _bannerUrl = publicUrl;
          _initialBannerUrl = publicUrl.trim();
        });
        SnackbarHelper.showSuccess(context, 'Banner image uploaded!');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to upload banner: $e');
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
          _bannerUrl = null;
          _initialBannerUrl = '';
        });
        SnackbarHelper.showSuccess(context, 'Banner reset to default theme');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to remove banner: $e');
      }
    } finally {
      if (mounted) setState(() => _isUploadingBanner = false);
    }
  }

  Future<void> _handleSave() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final gradYear = int.tryParse(_gradYearController.text.trim());
      final age = int.tryParse(_ageController.text.trim());
      await _profileService.updateProfile(
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        phone: _phoneController.text.trim(),
        age: age,
        sharePhoneOnProfile: _sharePhoneOnProfile,
        shareEmailOnProfile: _shareEmailOnProfile,
        headline: _headlineController.text.trim(),
        gradYear: gradYear,
        city: _cityController.text.trim(),
        house: EditProfileScreen.normalizeHouse(_houseController.text),
        industry: _industryController.text.trim(),
        company: _companyController.text.trim(),
        openToHelping: _openToHelpingController.text.trim(),
        lookingFor: _lookingForController.text.trim(),
        bio: _bioController.text.trim(),
        bannerUrl: _bannerUrl,
      );

      if (mounted) {
        Navigator.pop(context, true);
        SnackbarHelper.showSuccess(context, 'Profile updated successfully!');
      }
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(context, 'Failed to update profile: $e');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _confirmDeleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.danger(ctx).withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.delete_forever_rounded,
                color: AppColors.danger(ctx),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Delete Account?',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.heading(ctx),
                ),
              ),
            ),
          ],
        ),
        content: Text(
          'This action is permanent and cannot be undone. All your profile information, Waitaki heritage data, posts, comments, likes, and network connections will be completely erased.',
          style: TextStyle(fontSize: 13.5, color: AppColors.subtext(ctx), height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            ),
            child: const Text(
              'Permanently Delete',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isDeleting = true);

    try {
      await _profileService.deleteAccount();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Your account has been permanently deleted.'),
            backgroundColor: AppColors.navyDark,
          ),
        );

        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (_) => const AuthGate()),
          (route) => false,
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isDeleting = false);
        SnackbarHelper.showError(context, 'Failed to delete account: $e');
      }
    }
  }

  Widget _buildResponsiveFieldPair({
    required bool isMobile,
    required Widget first,
    required Widget second,
  }) {
    if (isMobile) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          first,
          const SizedBox(height: 14),
          second,
        ],
      );
    }
    return Row(
      children: [
        Expanded(child: first),
        const SizedBox(width: 14),
        Expanded(child: second),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final hasBanner = _bannerUrl != null && _bannerUrl!.trim().isNotEmpty;
    final isMobile = Responsive.isMobile(context);

    return PopScope(
      canPop: !_hasUnsavedChanges && !_isSaving && !_isDeleting,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          _requestClose();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.bg(context),
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            tooltip: 'Back',
            onPressed: _isSaving ? null : _requestClose,
          ),
          title: const Text(
            'Edit Profile',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: ElevatedButton(
              onPressed: _isSaving ? null : _handleSave,
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              ),
              child: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text('Save'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: SingleChildScrollView(
            padding: EdgeInsets.all(isMobile ? 16 : 24),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Profile Banner Section
                  Text(
                    'Profile Banner',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    height: 140,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      gradient: const LinearGradient(
                        colors: [AppColors.navyDark, AppColors.navyPrimary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasBanner)
                          CachedNetworkImage(
                            imageUrl: _bannerUrl!,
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
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black.withValues(alpha: 0.2),
                                Colors.transparent,
                                Colors.black.withValues(alpha: 0.4),
                              ],
                            ),
                          ),
                        ),
                        if (!hasBanner)
                          Positioned(
                            right: 18,
                            top: 20,
                            child: Icon(
                              Icons.school,
                              size: 70,
                              color: AppColors.goldAccent.withValues(
                                alpha: 0.15,
                              ),
                            ),
                          ),
                        Center(
                          child: _isUploadingBanner
                              ? Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.6),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: const [
                                      SizedBox(
                                        width: 16,
                                        height: 16,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                          color: Colors.white,
                                        ),
                                      ),
                                      SizedBox(width: 10),
                                      Text(
                                        'Uploading banner...',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                )
                              : Wrap(
                                  spacing: 10,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.center,
                                  children: [
                                    ElevatedButton.icon(
                                      onPressed: _pickAndUploadBanner,
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: AppColors.card(context),
                                        foregroundColor: AppColors.heading(context),
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 8,
                                        ),
                                        elevation: 2,
                                      ),
                                      icon: const Icon(Icons.camera_alt, size: 16),
                                      label: Text(
                                        hasBanner
                                            ? 'Change Banner'
                                            : 'Upload Banner',
                                      ),
                                    ),
                                    if (hasBanner)
                                      ElevatedButton.icon(
                                        onPressed: _handleRemoveBanner,
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: AppColors.crimson,
                                          foregroundColor: Colors.white,
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 14,
                                            vertical: 8,
                                          ),
                                          elevation: 2,
                                        ),
                                        icon: const Icon(
                                          Icons.delete_outline,
                                          size: 16,
                                        ),
                                        label: const Text('Reset'),
                                      ),
                                  ],
                                ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Recommended size: 1200 x 400 px (PNG, JPG, or WebP).',
                    style: TextStyle(fontSize: 11.5, color: AppColors.muted(context)),
                  ),
                  const SizedBox(height: 24),

                  // Basic Info
                  Text(
                    'Personal Information',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildResponsiveFieldPair(
                    isMobile: isMobile,
                    first: TextFormField(
                      controller: _firstNameController,
                      decoration: const InputDecoration(
                        labelText: 'First Name',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                    second: TextFormField(
                      controller: _lastNameController,
                      decoration: const InputDecoration(
                        labelText: 'Last Name',
                      ),
                      validator: (v) =>
                          v == null || v.trim().isEmpty ? 'Required' : null,
                    ),
                  ),
                  const SizedBox(height: 14),
                  _buildResponsiveFieldPair(
                    isMobile: isMobile,
                    first: TextFormField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'Phone Number',
                        hintText: 'e.g. 021 123 4567 or +64 21 123 4567',
                        prefixIcon: Icon(Icons.phone_outlined, size: 20),
                      ),
                    ),
                    second: TextFormField(
                      controller: _ageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Age',
                        hintText: 'e.g. 38',
                        prefixIcon: Icon(Icons.cake_outlined, size: 20),
                        errorMaxLines: 2,
                      ),
                      validator: EditProfileScreen.validateAge,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Material(
                    color: AppColors.cardMuted(context),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: AppColors.line(context)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
                          child: Text(
                            'Share my contact info',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading(context),
                            ),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          title: Text(
                            'Share email address',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.heading(context),
                            ),
                          ),
                          subtitle: Text(
                            'Allow other Old Boys to view your email',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.subtext(context),
                            ),
                          ),
                          value: _shareEmailOnProfile,
                          activeTrackColor: AppColors.navyPrimary,
                          onChanged: (val) {
                            setState(() => _shareEmailOnProfile = val);
                          },
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                          ),
                          title: Text(
                            'Share phone number',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: AppColors.heading(context),
                            ),
                          ),
                          subtitle: Text(
                            'Allow other Old Boys to view your phone number',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppColors.subtext(context),
                            ),
                          ),
                          value: _sharePhoneOnProfile,
                          activeTrackColor: AppColors.navyPrimary,
                          onChanged: (val) {
                            setState(() => _sharePhoneOnProfile = val);
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  // School Heritage
                  Text(
                    'Waitaki Heritage',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildResponsiveFieldPair(
                    isMobile: isMobile,
                    first: TextFormField(
                      controller: _gradYearController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Final Year / Class of',
                        hintText: 'e.g. 2012',
                        helperText: 'Accepted years: 1920–2035 (optional)',
                        helperMaxLines: 2,
                        errorMaxLines: 2,
                        prefixIcon: Icon(Icons.school_outlined, size: 20),
                      ),
                      validator: EditProfileScreen.validateGradYear,
                    ),
                    second: TextFormField(
                      controller: _houseController,
                      decoration: InputDecoration(
                        labelText: 'School House',
                        hintText: 'e.g. Don, Lee...',
                        helperText: 'Pick a Waitaki house from the menu',
                        helperMaxLines: 2,
                        errorMaxLines: 3,
                        prefixIcon: const Icon(Icons.shield_outlined, size: 20),
                        suffixIcon: PopupMenuButton<String>(
                          tooltip: 'Select school house',
                          icon: const Icon(Icons.arrow_drop_down),
                          onSelected: (val) {
                            setState(() => _houseController.text = val);
                          },
                          itemBuilder: (context) => _wbhsHouses
                              .map(
                                (h) => PopupMenuItem(
                                  value: h['name']!,
                                  child: Text('${h['name']} House (${h['color']})'),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                      validator: EditProfileScreen.validateHouse,
                    ),
                  ),
                  const SizedBox(height: 18),

                  // Location & Career
                  Text(
                    'Location & Profession',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _cityController,
                    decoration: const InputDecoration(
                      labelText: 'Current City / Location',
                      hintText: 'e.g. Auckland, New Zealand',
                      prefixIcon: Icon(Icons.location_city_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextFormField(
                    controller: _headlineController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Job Title / Headline',
                      hintText:
                          'e.g. Year 12 Student, Qualified Sparky, Farm Director, or Retired Engineer',
                      helperText:
                          'Your current study, trade, role, or what you do today',
                      helperMaxLines: 2,
                    ),
                  ),
                  const SizedBox(height: 18),
                  _buildResponsiveFieldPair(
                    isMobile: isMobile,
                    first: TextFormField(
                      controller: _companyController,
                      decoration: const InputDecoration(
                        labelText: 'Company / Organisation',
                        hintText: 'e.g. Waitaki BHS, Fonterra, or Self-Employed',
                        prefixIcon: Icon(Icons.business_outlined, size: 20),
                      ),
                    ),
                    second: TextFormField(
                      controller: _industryController,
                      focusNode: _industryFocusNode,
                      decoration: InputDecoration(
                        labelText: 'Industry Sector',
                        hintText: 'e.g. Agriculture or Student / High School',
                        helperText: _showCustomIndustryPrompt
                            ? 'Type your custom industry, study area, or activity'
                            : null,
                        helperMaxLines: 2,
                        prefixIcon: const Icon(Icons.category_outlined, size: 20),
                        suffixIcon: PopupMenuButton<String>(
                          tooltip: 'Select industry sector',
                          icon: const Icon(Icons.arrow_drop_down),
                          onSelected: (val) {
                            if (val == 'Other') {
                              setState(() {
                                _industryController.clear();
                                _showCustomIndustryPrompt = true;
                              });
                              _industryFocusNode.requestFocus();
                            } else {
                              setState(() {
                                _industryController.text = val;
                                _showCustomIndustryPrompt = false;
                              });
                            }
                          },
                          itemBuilder: (context) => _commonIndustries
                              .map(
                                (ind) => PopupMenuItem(
                                  value: ind,
                                  child: Text(ind),
                                ),
                              )
                              .toList(),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Community & Mentoring Section
                  Text(
                    'Community & Mentoring',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _openToHelpingController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Mentoring & Support',
                      hintText:
                          'e.g. Career advice, trades mentoring, or WBHS history',
                      helperText:
                          'Leave blank if you are not currently offering mentoring',
                      helperMaxLines: 2,
                      prefixIcon: Icon(Icons.volunteer_activism_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    controller: _lookingForController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      labelText: 'Looking For',
                      hintText:
                          'e.g. Reconnecting with classmates, work experience, or local contacts',
                      helperText:
                          'Optional — share how fellow Old Boys can help you',
                      helperMaxLines: 2,
                      prefixIcon: Icon(Icons.search_outlined, size: 20),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Bio Section
                  Text(
                    'About & Bio',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.heading(context),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: _bioController,
                    minLines: 4,
                    maxLines: 7,
                    maxLength: 800,
                    decoration: const InputDecoration(
                      labelText: 'Bio / Story',
                      hintText:
                          'Share a brief summary of your journey, your time at Waitaki Boys\', career milestones, or what you enjoy doing today...',
                      helperText:
                          'Displayed in your profile About section for other Old Boys to read.',
                      helperMaxLines: 3,
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 32),
                  Divider(color: AppColors.line(context)),
                  const SizedBox(height: 24),

                  // Danger Zone: Account Deletion
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      color: AppColors.danger(context).withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.danger(context).withValues(alpha: 0.25),
                        width: 1,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.danger(context),
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Danger Zone',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: AppColors.danger(context),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Permanently delete your Waitaki Old Boys Network account, profile, posts, connections, and personal data. This action cannot be reversed.',
                          style: TextStyle(
                            fontSize: 12.5,
                            color: AppColors.subtext(context),
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _isDeleting ? null : _confirmDeleteAccount,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: AppColors.danger(context),
                            side: BorderSide(color: AppColors.danger(context)),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 10,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          icon: _isDeleting
                              ? SizedBox(
                                  width: 16,
                                  height: 16,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.danger(context),
                                  ),
                                )
                              : const Icon(Icons.delete_forever_rounded, size: 18),
                          label: Text(
                            _isDeleting ? 'Deleting Account...' : 'Delete Account',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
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
