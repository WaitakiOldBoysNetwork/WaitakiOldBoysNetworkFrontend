import 'package:flutter/material.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_tokens.dart';

/// Composer launch preset so composer quick actions lead to tailored flows.
enum PostComposerPreset {
  standard,
  photo,
  reunion,
  achievement,
}

/// Shared pure utilities and reusable UI blocks for post composition on
/// both desktop dialogs and full-screen mobile routes.
class PostComposerHelpers {
  static const String reunionTag = '#Reunion2026';
  static const String achievementTag = '#WaitakiAchievement';

  static String initialContentForPreset(PostComposerPreset preset) {
    switch (preset) {
      case PostComposerPreset.reunion:
        return reunionTag;
      case PostComposerPreset.achievement:
        return achievementTag;
      case PostComposerPreset.standard:
      case PostComposerPreset.photo:
        return '';
    }
  }

  static String hintTextForPreset(PostComposerPreset preset) {
    switch (preset) {
      case PostComposerPreset.photo:
        return 'Add a caption for your photo...';
      case PostComposerPreset.reunion:
        return 'Share reunion plans, catch-ups, or Old Boys event details...';
      case PostComposerPreset.achievement:
        return 'Share a career milestone, award, or personal achievement...';
      case PostComposerPreset.standard:
        return 'What would you like to share? (e.g. career news, milestone, school memories, or upcoming get-togethers)...';
    }
  }

  static String titleForPreset(PostComposerPreset preset) {
    switch (preset) {
      case PostComposerPreset.photo:
        return 'Share a Photo';
      case PostComposerPreset.reunion:
        return 'Share Reunion or Event';
      case PostComposerPreset.achievement:
        return 'Share an Achievement';
      case PostComposerPreset.standard:
        return 'Share with Old Boys Network';
    }
  }

  /// Checks whether [text] already contains [hashtag] as a standalone token.
  static bool containsHashtag(String text, String hashtag) {
    final escaped = RegExp.escape(hashtag);
    return RegExp('(^|\\s)$escaped(?=\\s|\$)', caseSensitive: false)
        .hasMatch(text);
  }

  /// Idempotently toggles [hashtag] in [currentText] without duplicate tags or
  /// leading/trailing orphan whitespace.
  static String toggleHashtagText(String currentText, String hashtag) {
    final escaped = RegExp.escape(hashtag);
    final pattern = RegExp('(^|\\s)$escaped(?=\\s|\$)', caseSensitive: false);
    if (pattern.hasMatch(currentText)) {
      final cleaned = currentText
          .replaceAll(pattern, ' ')
          .replaceAll(RegExp(r' {2,}'), ' ')
          .trim();
      return cleaned;
    }

    final trimmed = currentText.trimRight();
    if (trimmed.isEmpty) {
      return hashtag;
    }
    return '$trimmed $hashtag';
  }

  /// Combines optional reunion/event metadata with main post body.
  static String buildFinalPostContent({
    required String content,
    String? eventDate,
    String? eventLocation,
  }) {
    final trimmedContent = content.trim();
    final cleanDate = (eventDate ?? '').trim();
    final cleanLocation = (eventLocation ?? '').trim();
    final eventParts = <String>[
      if (cleanDate.isNotEmpty) 'Date: $cleanDate',
      if (cleanLocation.isNotEmpty) 'Location: $cleanLocation',
    ];
    if (eventParts.isEmpty) return trimmedContent;
    final header = 'Event Details (${eventParts.join(' | ')})';
    if (trimmedContent.isEmpty) return header;
    return '$header\n\n$trimmedContent';
  }

  /// Prompts the user before discarding an in-progress post draft.
  static Future<bool> confirmDiscardDraft(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Discard draft?'),
        content: const Text(
          'You have unsaved changes in your post. Are you sure you want to discard them?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Keep editing'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.crimson,
              foregroundColor: Colors.white,
            ),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return result == true;
  }
}

/// Inline validation/publish error banner displayed inside modal/full-screen composers
/// so errors are never hidden behind dialog barriers.
class ComposerErrorBanner extends StatelessWidget {
  final String message;
  final VoidCallback? onDismiss;

  const ComposerErrorBanner({
    super.key,
    required this.message,
    this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = AppColors.isDark(context);
    final borderColor = isDark
        ? Colors.redAccent.withValues(alpha: 0.5)
        : AppColors.crimson.withValues(alpha: 0.35);
    final bgColor = isDark
        ? AppColors.crimson.withValues(alpha: 0.18)
        : AppColors.crimson.withValues(alpha: 0.08);
    final textColor = isDark ? Colors.red.shade200 : AppColors.crimson;

    return Semantics(
      liveRegion: true,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: borderColor),
        ),
        child: Row(
          children: [
            Icon(Icons.error_outline, size: 18, color: textColor),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  color: textColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (onDismiss != null)
              IconButton(
                onPressed: onDismiss,
                tooltip: 'Dismiss message',
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                icon: Icon(Icons.close, size: 16, color: textColor),
              ),
          ],
        ),
      ),
    );
  }
}
