import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/date_formatter.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/connection.dart';
import '../../models/profile.dart';
import '../../services/directory_service.dart';
import '../../services/supabase_service.dart';
import '../profile/profile_screen.dart';
import '../../core/constants/app_tokens.dart';

class ConnectionsScreen extends StatefulWidget {
  final List<Widget>? appBarActions;
  final ValueChanged<int>? onPendingCountChanged;
  @visibleForTesting
  final List<Connection>? initialPendingRequests;
  @visibleForTesting
  final Map<String, Connection>? initialConnections;
  @visibleForTesting
  final String? currentUserIdOverride;
  @visibleForTesting
  final Future<void> Function(String connectionId, ConnectionStatus status)?
      onRespondOverride;
  @visibleForTesting
  final Future<void> Function(String connectionId)? onRemoveOverride;
  @visibleForTesting
  final Future<void> Function()? onRefreshOverride;

  const ConnectionsScreen({
    super.key,
    this.appBarActions,
    this.onPendingCountChanged,
    this.initialPendingRequests,
    this.initialConnections,
    this.currentUserIdOverride,
    this.onRespondOverride,
    this.onRemoveOverride,
    this.onRefreshOverride,
  });

  @override
  State<ConnectionsScreen> createState() => _ConnectionsScreenState();
}

class _ConnectionsScreenState extends State<ConnectionsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _directoryService = DirectoryService();

  List<Connection> _pendingRequests = [];
  Map<String, Connection> _myConnections = {};
  bool _isLoading = true;
  String? _errorMessage;
  final Set<String> _processingIds = {};
  int _lastHandledConnectionsVersion =
      DirectoryService.connectionsVersion.value;

  String? get _effectiveCurrentUserId =>
      widget.currentUserIdOverride ?? SupabaseService.currentUserId;

  bool get _hasTestFixtures =>
      !SupabaseService.isInitialized &&
      (widget.initialPendingRequests != null ||
          widget.initialConnections != null);

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    DirectoryService.connectionsVersion.addListener(_onConnectionsChanged);
    if (_hasTestFixtures) {
      _pendingRequests =
          List<Connection>.from(widget.initialPendingRequests ?? const []);
      _myConnections =
          Map<String, Connection>.from(widget.initialConnections ?? const {});
      _isLoading = false;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          widget.onPendingCountChanged?.call(_pendingRequests.length);
        }
      });
    } else {
      _loadData();
    }
  }

  @override
  void dispose() {
    DirectoryService.connectionsVersion.removeListener(_onConnectionsChanged);
    _tabController.dispose();
    super.dispose();
  }

  void _onConnectionsChanged() {
    final currentVersion = DirectoryService.connectionsVersion.value;
    if (!mounted ||
        _hasTestFixtures ||
        currentVersion == _lastHandledConnectionsVersion) {
      return;
    }
    _lastHandledConnectionsVersion = currentVersion;
    _loadData();
  }

  bool get _hasAnyLoadedData =>
      _pendingRequests.isNotEmpty || _myConnections.isNotEmpty;

  Future<void> _loadData({bool forceNetwork = false}) async {
    if (_hasTestFixtures && !forceNetwork) {
      setState(() {
        _isLoading = false;
        _errorMessage = null;
      });
      widget.onPendingCountChanged?.call(_pendingRequests.length);
      return;
    }

    final keepExistingOnError = _hasAnyLoadedData;
    setState(() {
      if (!keepExistingOnError) {
        _isLoading = true;
      }
      _errorMessage = null;
    });

    try {
      if (widget.onRefreshOverride != null) {
        await widget.onRefreshOverride!();
        if (!mounted) return;
        setState(() {
          _isLoading = false;
          _errorMessage = null;
        });
        return;
      }

      final results = await Future.wait([
        _directoryService.getPendingRequestsForMe(),
        _directoryService.getMyConnections(forceRefresh: true),
      ]);

      if (!mounted) return;
      final pending = results[0] as List<Connection>;
      final conns = results[1] as Map<String, Connection>;
      setState(() {
        _pendingRequests = pending;
        _myConnections = conns;
        _isLoading = false;
        _lastHandledConnectionsVersion =
            DirectoryService.connectionsVersion.value;
      });
      if (SupabaseService.isInitialized || widget.initialPendingRequests != null) {
        widget.onPendingCountChanged?.call(pending.length);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = ErrorFormatter.friendlyMessage(
          e,
          fallback:
              'Could not load your network right now. Please check your connection and try again.',
        );
        _isLoading = false;
      });
    }
  }

  Future<void> _handleResponse(
    Connection conn,
    ConnectionStatus status,
  ) async {
    setState(() => _processingIds.add(conn.id));

    try {
      if (widget.onRespondOverride != null) {
        await widget.onRespondOverride!(conn.id, status);
      } else {
        await _directoryService.respondToConnectionRequest(
          connectionId: conn.id,
          status: status,
        );
      }

      if (!mounted) return;
      setState(() {
        _pendingRequests.removeWhere((c) => c.id == conn.id);
        final otherId = conn.otherUserIdFor(_effectiveCurrentUserId);
        if (status == ConnectionStatus.accepted) {
          _myConnections[otherId] = Connection(
            id: conn.id,
            requesterId: conn.requesterId,
            recipientId: conn.recipientId,
            status: ConnectionStatus.accepted,
            createdAt: conn.createdAt,
            updatedAt: DateTime.now(),
            requester: conn.requester,
            recipient: conn.recipient,
          );
        } else {
          _myConnections.removeWhere((_, c) => c.id == conn.id);
        }
      });
      widget.onPendingCountChanged?.call(_pendingRequests.length);

      SnackbarHelper.showSuccess(
        context,
        status == ConnectionStatus.accepted
            ? 'Connection accepted!'
            : 'Request ignored.',
      );

      if (!_hasTestFixtures) {
        await _loadData();
      }
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Could not update request right now. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _processingIds.remove(conn.id));
    }
  }

  Future<void> _confirmAndRemoveConnection(
    Connection conn,
    Profile? otherProfile,
  ) async {
    final name = otherProfile?.fullName ?? 'this Old Boy';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Remove connection?'),
        content: Text(
          'Are you sure you want to remove $name from your connections?',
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

    await _removeConnection(
      conn,
      successMessage: 'Removed $name from your connections.',
    );
  }

  Future<void> _removeConnection(
    Connection conn, {
    required String successMessage,
  }) async {
    setState(() => _processingIds.add(conn.id));
    try {
      if (widget.onRemoveOverride != null) {
        await widget.onRemoveOverride!(conn.id);
      } else {
        await _directoryService.removeConnection(conn.id);
      }
      if (!mounted) return;
      setState(() {
        _pendingRequests.removeWhere((c) => c.id == conn.id);
        _myConnections.removeWhere((_, c) => c.id == conn.id);
      });
      widget.onPendingCountChanged?.call(_pendingRequests.length);
      SnackbarHelper.showSuccess(context, successMessage);
      if (!_hasTestFixtures) {
        await _loadData();
      }
    } catch (_) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Could not update connection right now. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _processingIds.remove(conn.id));
    }
  }

  void _openProfile(Connection conn, Profile? otherProfile) {
    final otherId = otherProfile?.userId ??
        otherProfile?.id ??
        conn.otherUserIdFor(_effectiveCurrentUserId);
    if (otherId.isEmpty) return;

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProfileScreen(
          userId: otherId,
          initialProfile: otherProfile,
          initialConnection: conn,
          currentUserIdOverride: widget.currentUserIdOverride,
        ),
      ),
    );
  }

  List<Connection> get _sentRequests {
    final uid = _effectiveCurrentUserId;
    return _myConnections.values.where((c) => c.isOutgoingFor(uid)).toList();
  }

  List<Connection> get _acceptedConnections => _myConnections.values
      .where((c) => c.status == ConnectionStatus.accepted)
      .toList();

  @override
  Widget build(BuildContext context) {
    final sentCount = _sentRequests.length;

    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        title: const Text(
          'My Network',
          style: TextStyle(fontSize: AppFontSize.headline, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : () => _loadData(forceNetwork: true),
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh network',
          ),
          ...?widget.appBarActions,
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.brand(context),
          unselectedLabelColor: AppColors.subtext(context),
          indicatorColor: AppColors.brand(context),
          indicatorWeight: 3,
          labelPadding: const EdgeInsets.symmetric(horizontal: 6),
          tabs: [
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text(
                      'Invitations',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (_pendingRequests.isNotEmpty) ...[
                    const SizedBox(width: 5),
                    _buildTabCountPill(
                      '${_pendingRequests.length}',
                      color: AppColors.crimson,
                    ),
                  ],
                ],
              ),
            ),
            Tab(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Flexible(
                    child: Text('Sent', overflow: TextOverflow.ellipsis),
                  ),
                  if (sentCount > 0) ...[
                    const SizedBox(width: 5),
                    _buildTabCountPill(
                      '$sentCount',
                      color: AppColors.navyLight,
                    ),
                  ],
                ],
              ),
            ),
            const Tab(text: 'Connections'),
          ],
        ),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _isLoading
              ? Center(
                  child: CircularProgressIndicator(
                    color: AppColors.brand(context),
                  ),
                )
              : _errorMessage != null && !_hasAnyLoadedData
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.wifi_off_rounded,
                              size: 44,
                              color: AppColors.muted(context),
                            ),
                            const SizedBox(height: 12),
                            Text(
                              _errorMessage!,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: AppFontSize.callout,
                                color: AppColors.subtext(context),
                              ),
                            ),
                            const SizedBox(height: 16),
                            ElevatedButton.icon(
                              onPressed: () => _loadData(forceNetwork: true),
                              icon: const Icon(Icons.refresh, size: 18),
                              label: const Text('Retry'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        if (_errorMessage != null)
                          Container(
                            margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger(context)
                                  .withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(AppRadius.md),
                              border: Border.all(
                                color: AppColors.danger(context)
                                    .withValues(alpha: 0.3),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.wifi_off_rounded,
                                  size: 18,
                                  color: AppColors.danger(context),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    _errorMessage!,
                                    style: TextStyle(
                                      fontSize: AppFontSize.footnote,
                                      color: AppColors.heading(context),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                TextButton(
                                  onPressed: () => _loadData(forceNetwork: true),
                                  child: const Text('Retry'),
                                ),
                              ],
                            ),
                          ),
                        Expanded(
                          child: TabBarView(
                            controller: _tabController,
                            children: [
                              _buildPendingTab(),
                              _buildSentTab(),
                              _buildConnectionsTab(),
                            ],
                          ),
                        ),
                      ],
                    ),
        ),
      ),
    );
  }

  Widget _buildTabCountPill(String text, {required Color color}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: AppFontSize.caption2,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildAvatar(Profile? profile, {double radius = 22}) {
    return CircleAvatar(
      radius: radius,
      backgroundColor: AppColors.brand(context).withValues(alpha: 0.12),
      backgroundImage:
          (profile?.avatarUrl != null && profile!.avatarUrl!.isNotEmpty)
              ? CachedNetworkImageProvider(profile.avatarUrl!)
              : null,
      child: (profile?.avatarUrl == null || profile!.avatarUrl!.isEmpty)
          ? Text(
              profile?.initials ?? 'OB',
              style: TextStyle(
                fontSize: radius >= 24 ? AppFontSize.callout : AppFontSize.footnote,
                fontWeight: FontWeight.bold,
                color: AppColors.brand(context),
              ),
            )
          : null,
    );
  }

  Widget _buildPendingTab() {
    if (_pendingRequests.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.inbox_outlined,
                size: 48,
                color: AppColors.muted(context),
              ),
              const SizedBox(height: 12),
              Text(
                'No pending connection requests',
                style: TextStyle(
                  fontSize: AppFontSize.body,
                  color: AppColors.subtext(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isMobile = Responsive.isMobile(context);

    return RefreshIndicator(
      onRefresh: () => _loadData(forceNetwork: true),
      color: AppColors.brand(context),
      child: ListView.builder(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        itemCount: _pendingRequests.length,
        itemBuilder: (context, index) {
          final conn = _pendingRequests[index];
          final requester = conn.otherProfileFor(_effectiveCurrentUserId);
          final isProcessing = _processingIds.contains(conn.id);

          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: () => _openProfile(conn, requester),
              child: Padding(
                padding: EdgeInsets.all(isMobile ? 14 : 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildAvatar(requester, radius: isMobile ? 22 : 24),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            requester?.fullName ?? 'Old Boy Member',
                            style: TextStyle(
                              fontSize: AppFontSize.body,
                              fontWeight: FontWeight.w700,
                              color: AppColors.heading(context),
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          if (requester?.gradYear != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              DateFormatter.formatGradYear(requester?.gradYear),
                              style: TextStyle(
                                fontSize: AppFontSize.caption,
                                color: AppColors.isDark(context)
                                    ? AppColors.goldAccent
                                    : AppColors.goldDark,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                          if (requester?.headline != null &&
                              requester!.headline!.trim().isNotEmpty) ...[
                            const SizedBox(height: 2),
                            Text(
                              requester.headline!,
                              style: TextStyle(
                                fontSize: AppFontSize.footnote,
                                color: AppColors.subtext(context),
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              ElevatedButton(
                                onPressed: isProcessing
                                    ? null
                                    : () => _handleResponse(
                                          conn,
                                          ConnectionStatus.accepted,
                                        ),
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: isProcessing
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
                              OutlinedButton(
                                onPressed: isProcessing
                                    ? null
                                    : () => _handleResponse(
                                          conn,
                                          ConnectionStatus.rejected,
                                        ),
                                style: OutlinedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 8,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('Ignore'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSentTab() {
    final sentList = _sentRequests;

    if (sentList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.outbox_outlined,
                size: 48,
                color: AppColors.muted(context),
              ),
              const SizedBox(height: 12),
              Text(
                'No sent connection requests',
                style: TextStyle(
                  fontSize: AppFontSize.body,
                  color: AppColors.subtext(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Requests you send from the Feed or Directory appear here.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: AppFontSize.footnote,
                  color: AppColors.muted(context),
                ),
              ),
            ],
          ),
        ),
      );
    }

    final isMobile = Responsive.isMobile(context);

    return RefreshIndicator(
      onRefresh: () => _loadData(forceNetwork: true),
      color: AppColors.brand(context),
      child: ListView.builder(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        itemCount: sentList.length,
        itemBuilder: (context, index) {
          final conn = sentList[index];
          final otherProfile = conn.otherProfileFor(_effectiveCurrentUserId);
          final isProcessing = _processingIds.contains(conn.id);

          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: () => _openProfile(conn, otherProfile),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAvatar(otherProfile),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMemberSummary(otherProfile),
                        ),
                        if (!isMobile) ...[
                          const SizedBox(width: 8),
                          _buildSentActions(conn, isProcessing),
                        ],
                      ],
                    ),
                    if (isMobile) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _buildSentActions(conn, isProcessing),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildSentActions(Connection conn, bool isProcessing) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.warning.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: const Text(
            'Pending',
            style: TextStyle(
              fontSize: AppFontSize.caption,
              fontWeight: FontWeight.w600,
              color: AppColors.warning,
            ),
          ),
        ),
        OutlinedButton(
          onPressed: isProcessing
              ? null
              : () => _removeConnection(
                    conn,
                    successMessage: 'Connection request cancelled.',
                  ),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            visualDensity: VisualDensity.compact,
          ),
          child: isProcessing
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Cancel Request'),
        ),
      ],
    );
  }

  Widget _buildConnectionsTab() {
    final acceptedList = _acceptedConnections;

    if (acceptedList.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.handshake_outlined,
                size: 48,
                color: AppColors.muted(context),
              ),
              const SizedBox(height: 12),
              Text(
                'No active connections yet.',
                style: TextStyle(
                  fontSize: AppFontSize.body,
                  color: AppColors.subtext(context),
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Explore the Directory to connect with Old Boys!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: AppFontSize.footnote, color: AppColors.muted(context)),
              ),
            ],
          ),
        ),
      );
    }

    final isMobile = Responsive.isMobile(context);

    return RefreshIndicator(
      onRefresh: () => _loadData(forceNetwork: true),
      color: AppColors.brand(context),
      child: ListView.builder(
        padding: EdgeInsets.all(isMobile ? 12 : 16),
        itemCount: acceptedList.length,
        itemBuilder: (context, index) {
          final conn = acceptedList[index];
          final otherProfile = conn.otherProfileFor(_effectiveCurrentUserId);
          final isProcessing = _processingIds.contains(conn.id);

          return Card(
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.lg),
              onTap: () => _openProfile(conn, otherProfile),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildAvatar(otherProfile),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _buildMemberSummary(otherProfile),
                        ),
                        if (!isMobile) ...[
                          const SizedBox(width: 8),
                          _buildConnectedActions(
                            conn,
                            otherProfile,
                            isProcessing,
                          ),
                        ],
                      ],
                    ),
                    if (isMobile) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: _buildConnectedActions(
                          conn,
                          otherProfile,
                          isProcessing,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildMemberSummary(Profile? profile) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 4,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              profile?.fullName ?? 'Waitaki Old Boy',
              style: TextStyle(
                fontSize: AppFontSize.body,
                fontWeight: FontWeight.w700,
                color: AppColors.heading(context),
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            if (profile?.gradYear != null)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.brand(context).withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Text(
                  DateFormatter.shortGradYear(profile?.gradYear),
                  style: TextStyle(
                    fontSize: AppFontSize.caption2,
                    fontWeight: FontWeight.w700,
                    color: AppColors.brand(context),
                  ),
                ),
              ),
          ],
        ),
        if (profile?.headline != null &&
            profile!.headline!.trim().isNotEmpty) ...[
          const SizedBox(height: 2),
          Text(
            profile.headline!,
            style: TextStyle(
              fontSize: AppFontSize.footnote,
              color: AppColors.subtext(context),
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ],
    );
  }

  Widget _buildConnectedActions(
    Connection conn,
    Profile? otherProfile,
    bool isProcessing,
  ) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.success.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: const Text(
            'Connected',
            style: TextStyle(
              fontSize: AppFontSize.caption,
              fontWeight: FontWeight.w600,
              color: AppColors.success,
            ),
          ),
        ),
        OutlinedButton(
          onPressed: isProcessing
              ? null
              : () => _confirmAndRemoveConnection(conn, otherProfile),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            visualDensity: VisualDensity.compact,
          ),
          child: isProcessing
              ? const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Remove'),
        ),
      ],
    );
  }
}
