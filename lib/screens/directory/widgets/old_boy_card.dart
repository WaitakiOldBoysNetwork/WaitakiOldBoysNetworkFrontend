import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/utils/date_formatter.dart';
import '../../../models/connection.dart';
import '../../../models/profile.dart';
import '../../../core/constants/app_tokens.dart';

class OldBoyCard extends StatelessWidget {
  final Profile profile;
  final ConnectionStatus connectionStatus;
  final bool isSelf;
  final bool isConnecting;
  final bool isIncomingRequest;
  final bool isResponding;
  final VoidCallback? onConnectPressed;
  final VoidCallback? onAcceptPressed;
  final VoidCallback? onIgnorePressed;
  final VoidCallback? onTapProfile;

  const OldBoyCard({
    super.key,
    required this.profile,
    required this.connectionStatus,
    this.isSelf = false,
    this.isConnecting = false,
    this.isIncomingRequest = false,
    this.isResponding = false,
    this.onConnectPressed,
    this.onAcceptPressed,
    this.onIgnorePressed,
    this.onTapProfile,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxWidth < 360 ||
            MediaQuery.sizeOf(context).width < 480;

        return Card(
          child: InkWell(
            onTap: onTapProfile,
            borderRadius: BorderRadius.circular(AppRadius.lg),
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 14 : 16),
              child: isCompact
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            _buildAvatar(context, radius: 22),
                            const SizedBox(width: 12),
                            Expanded(child: _buildDetails(context)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Align(
                          alignment: Alignment.centerRight,
                          child: _buildActionButton(context),
                        ),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAvatar(context, radius: 26),
                        const SizedBox(width: 14),
                        Expanded(child: _buildDetails(context)),
                        const SizedBox(width: 8),
                        _buildActionButton(context),
                      ],
                    ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildAvatar(BuildContext context, {required double radius}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brand(context).withValues(alpha: 0.12),
      backgroundImage:
          (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty)
              ? CachedNetworkImageProvider(profile.avatarUrl!)
              : null,
      child: (profile.avatarUrl == null || profile.avatarUrl!.isEmpty)
          ? Text(
              profile.initials,
              style: TextStyle(
                fontSize: radius >= 26 ? AppFontSize.headline : AppFontSize.callout,
                fontWeight: FontWeight.bold,
                color: AppColors.brand(context),
              ),
            )
          : null,
    );
  }

  Widget _buildDetails(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              profile.fullName,
              style: TextStyle(
                fontSize: AppFontSize.body,
                fontWeight: FontWeight.w700,
                color: AppColors.heading(context),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (profile.gradYear != null)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color: AppColors.brand(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  DateFormatter.shortGradYear(profile.gradYear),
                  style: TextStyle(
                    fontSize: AppFontSize.caption2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand(context),
                  ),
                ),
              ),
          ],
        ),
        if (profile.headline != null &&
            profile.headline!.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            profile.headline!,
            style: TextStyle(
              fontSize: AppFontSize.footnote,
              color: AppColors.subtext(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ] else if (profile.bio != null && profile.bio!.trim().isNotEmpty) ...[
          const SizedBox(height: 3),
          Text(
            profile.bio!,
            style: TextStyle(
              fontSize: AppFontSize.footnote,
              color: AppColors.subtext(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
        if (profile.city != null && profile.city!.trim().isNotEmpty) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(
                Icons.location_on_outlined,
                size: 13,
                color: AppColors.muted(context),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  profile.city!,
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
      ],
    );
  }

  Widget _buildActionButton(BuildContext context) {
    if (isSelf) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cardMuted(context),
          borderRadius: BorderRadius.circular(AppRadius.sm),
        ),
        child: Text(
          'You',
          style: TextStyle(
            fontSize: AppFontSize.caption,
            fontWeight: FontWeight.w600,
            color: AppColors.muted(context),
          ),
        ),
      );
    }

    if (!profile.isRegisteredAccount) {
      return Tooltip(
        message: 'This Old Boy has not created an account yet',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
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
                size: 14,
                color: AppColors.subtext(context),
              ),
              const SizedBox(width: 4),
              Text(
                'Not yet joined',
                style: TextStyle(
                  fontSize: AppFontSize.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.subtext(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    switch (connectionStatus) {
      case ConnectionStatus.accepted:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.success.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(Icons.check, size: 14, color: AppColors.success),
              SizedBox(width: 4),
              Text(
                'Connected',
                style: TextStyle(
                  fontSize: AppFontSize.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.success,
                ),
              ),
            ],
          ),
        );

      case ConnectionStatus.pending:
        if (isIncomingRequest) {
          return Wrap(
            spacing: 6,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              OutlinedButton(
                onPressed: isResponding ? null : onIgnorePressed,
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(
                    fontSize: AppFontSize.caption,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Ignore'),
              ),
              ElevatedButton(
                onPressed: isResponding ? null : onAcceptPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.navyPrimary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  visualDensity: VisualDensity.compact,
                  textStyle: const TextStyle(
                    fontSize: AppFontSize.caption,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                child: isResponding
                    ? const SizedBox(
                        width: 12,
                        height: 12,
                        child: CircularProgressIndicator(
                          strokeWidth: 1.5,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Accept'),
              ),
            ],
          );
        }
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: Border.all(color: AppColors.warning.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: const [
              Icon(
                Icons.access_time_rounded,
                size: 14,
                color: AppColors.warning,
              ),
              SizedBox(width: 4),
              Text(
                'Request Sent',
                style: TextStyle(
                  fontSize: AppFontSize.caption,
                  fontWeight: FontWeight.w600,
                  color: AppColors.warning,
                ),
              ),
            ],
          ),
        );

      case ConnectionStatus.rejected:
      case ConnectionStatus.none:
        return OutlinedButton.icon(
          onPressed: isConnecting ? null : onConnectPressed,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            visualDensity: VisualDensity.compact,
            textStyle: const TextStyle(
              fontSize: AppFontSize.caption,
              fontWeight: FontWeight.bold,
            ),
          ),
          icon: isConnecting
              ? const SizedBox(
                  width: 12,
                  height: 12,
                  child: CircularProgressIndicator(strokeWidth: 1.5),
                )
              : const Icon(Icons.person_add_alt_1_outlined, size: 14),
          label: const Text('Connect'),
        );
    }
  }
}

/// Backward compatibility alias
typedef AlumniCard = OldBoyCard;
