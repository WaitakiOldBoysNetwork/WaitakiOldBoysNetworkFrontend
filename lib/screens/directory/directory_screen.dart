import 'dart:async';

import 'package:flutter/material.dart';

import '../../core/constants/app_colors.dart';
import '../../core/utils/error_formatter.dart';
import '../../core/utils/responsive.dart';
import '../../core/utils/snackbar_helper.dart';
import '../../models/connection.dart';
import '../../models/profile.dart';
import '../../services/directory_service.dart';
import '../../services/supabase_service.dart';
import '../profile/profile_screen.dart';
import 'widgets/directory_filter_picker.dart';
import 'widgets/old_boy_card.dart';
import '../../core/constants/app_tokens.dart';

class DirectoryScreen extends StatefulWidget {
  final List<Widget>? appBarActions;

  const DirectoryScreen({super.key, this.appBarActions});

  @override
  State<DirectoryScreen> createState() => _DirectoryScreenState();
}

class _DirectoryScreenState extends State<DirectoryScreen> {
  final _directoryService = DirectoryService();
  final _searchController = TextEditingController();

  List<Profile> _oldBoys = [];
  Map<String, Connection> _myConnections = {};
  final Set<String> _connectingIds = {};
  final Set<String> _respondingIds = {};

  bool _isLoading = true;
  String? _errorMessage;

  // Active filters
  String? _selectedHouse;
  int? _selectedGradYear;
  int? _selectedAge;

  Timer? _debounce;
  int _lastHandledConnectionsVersion =
      DirectoryService.connectionsVersion.value;

  static const List<String> _wbhsHouses = [
    'Don',
    'Founders',
    'Forrester',
    'Lee',
    'Harkness',
    'Milner',
    'Sutherland',
  ];

  bool get _hasActiveFilters =>
      _selectedHouse != null ||
      _selectedGradYear != null ||
      _selectedAge != null ||
      _searchController.text.isNotEmpty;

  @override
  void initState() {
    super.initState();
    DirectoryService.connectionsVersion.addListener(_onConnectionsChanged);
    _loadDirectory();
  }

  @override
  void dispose() {
    DirectoryService.connectionsVersion.removeListener(_onConnectionsChanged);
    _debounce?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  void _onConnectionsChanged() {
    final currentVersion = DirectoryService.connectionsVersion.value;
    if (!mounted || currentVersion == _lastHandledConnectionsVersion) return;
    _lastHandledConnectionsVersion = currentVersion;
    _refreshConnections();
  }

  Future<void> _refreshConnections() async {
    try {
      final conns = await _directoryService.getMyConnections();
      if (!mounted) return;
      setState(() {
        _myConnections = conns;
        _lastHandledConnectionsVersion =
            DirectoryService.connectionsVersion.value;
      });
    } catch (_) {}
  }

  void _onSearchChanged(String query) {
    setState(() {});
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      _loadDirectory();
    });
  }

  void _clearFilters() {
    setState(() {
      _selectedHouse = null;
      _selectedGradYear = null;
      _selectedAge = null;
      _searchController.clear();
    });
    _loadDirectory();
  }

  Future<void> _loadDirectory() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _directoryService.searchOldBoys(
          query: _searchController.text.trim(),
          gradYear: _selectedGradYear,
          house: _selectedHouse,
          age: _selectedAge,
        ),
        _directoryService.getMyConnections(),
      ]);

      if (mounted) {
        setState(() {
          _oldBoys = results[0] as List<Profile>;
          _myConnections = results[1] as Map<String, Connection>;
          _isLoading = false;
          _lastHandledConnectionsVersion =
              DirectoryService.connectionsVersion.value;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = ErrorFormatter.friendlyMessage(
            e,
            fallback: 'Could not load the directory right now. Please try again.',
          );
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _handleConnect(Profile profile) async {
    if (!profile.isRegisteredAccount) {
      SnackbarHelper.showInfo(
        context,
        '${profile.fullName} has not joined the app yet.',
      );
      return;
    }
    final targetId = profile.userId!;
    setState(() => _connectingIds.add(targetId));

    try {
      await _directoryService.sendConnectionRequest(targetId);
      if (mounted) {
        SnackbarHelper.showSuccess(
          context,
          'Connection request sent to ${profile.fullName}!',
        );
        final updatedConns = await _directoryService.getMyConnections();
        if (!mounted) return;
        setState(() {
          _myConnections = updatedConns;
          _lastHandledConnectionsVersion =
              DirectoryService.connectionsVersion.value;
        });
      }
    } catch (e) {
      if (mounted) {
        if (DirectoryService.isDuplicateConnectionError(e)) {
          SnackbarHelper.showInfo(
            context,
            'Connection request already pending or sent.',
          );
          await _refreshConnections();
        } else {
          SnackbarHelper.showError(
            context,
            'Could not send connection request right now. Please try again.',
          );
        }
      }
    } finally {
      if (mounted) setState(() => _connectingIds.remove(targetId));
    }
  }

  Future<void> _handleRespond(
    Profile profile,
    Connection connection,
    ConnectionStatus decision,
  ) async {
    final profileKey = profile.userId ?? profile.id;
    setState(() => _respondingIds.add(profileKey));

    try {
      await _directoryService.respondToConnectionRequest(
        connectionId: connection.id,
        status: decision,
      );
      final updatedConns = await _directoryService.getMyConnections();
      if (!mounted) return;
      setState(() {
        _myConnections = updatedConns;
        _lastHandledConnectionsVersion =
            DirectoryService.connectionsVersion.value;
      });
      SnackbarHelper.showSuccess(
        context,
        decision == ConnectionStatus.accepted
            ? 'You are now connected with ${profile.fullName}!'
            : 'Invitation from ${profile.fullName} ignored.',
      );
    } catch (e) {
      if (mounted) {
        SnackbarHelper.showError(
          context,
          'Could not update connection request. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _respondingIds.remove(profileKey));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg(context),
      appBar: AppBar(
        title: const Text(
          'Old Boys Directory',
          style: TextStyle(fontSize: AppFontSize.headline, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            onPressed: _isLoading ? null : _loadDirectory,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh directory',
          ),
          ...?widget.appBarActions,
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 860),
          child: Column(
            children: [
              // Search & Filter Box
              Container(
                padding: EdgeInsets.fromLTRB(
                  Responsive.isMobile(context) ? 12 : 16,
                  12,
                  Responsive.isMobile(context) ? 12 : 16,
                  12,
                ),
                color: AppColors.card(context),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Connect with past pupils ("Old Boys") and current Waitaki Boys\' students.',
                        style: TextStyle(
                          fontSize: AppFontSize.footnote,
                          color: AppColors.subtext(context),
                        ),
                      ),
                    ),
                    // Top Search Bar (Live Debounced Search Querying Member Fields)
                    TextField(
                      controller: _searchController,
                      onChanged: _onSearchChanged,
                      decoration: InputDecoration(
                        hintText: 'Search member names...',
                        helperText:
                            'Search by name, house, industry, company, or city',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear, size: 18),
                                tooltip: 'Clear search',
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() {});
                                  _loadDirectory();
                                },
                              )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Filter Row Directly Below Search (Wrap prevents clipping on mobile/tablet)
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        // House Filter Dropdown
                        _buildHouseFilterChip(),

                        // Graduation Year Searchable Filter
                        _buildGradYearFilterChip(),

                        // Age Searchable Filter
                        _buildAgeFilterChip(),

                        // Clear Filters Button (When any filter is active)
                        if (_hasActiveFilters)
                          InkWell(
                            onTap: _clearFilters,
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 7,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.danger(context)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(AppRadius.lg),
                                border: Border.all(
                                  color: AppColors.danger(context)
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.filter_alt_off_outlined,
                                    size: 15,
                                    color: AppColors.danger(context),
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    'Clear Filters',
                                    style: TextStyle(
                                      fontSize: AppFontSize.footnote,
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.danger(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),

              // Results Grid / List
              Expanded(
                child: RefreshIndicator(
                  onRefresh: _loadDirectory,
                  color: AppColors.brand(context),
                  child: _buildResultsView(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildResultsView() {
    if (_isLoading) {
      return Center(
        child: CircularProgressIndicator(color: AppColors.brand(context)),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: AppColors.danger(context),
              ),
              const SizedBox(height: 12),
              Text(
                _errorMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.subtext(context)),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loadDirectory,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_oldBoys.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.people_outline,
                size: 48,
                color: AppColors.muted(context),
              ),
              const SizedBox(height: 14),
              Text(
                _hasActiveFilters
                    ? 'No Old Boys found matching your search and filter criteria.'
                    : 'No registered Old Boys yet.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.subtext(context),
                  fontSize: AppFontSize.body,
                  fontWeight: FontWeight.w600,
                ),
              ),
              if (_hasActiveFilters) ...[
                const SizedBox(height: 12),
                TextButton.icon(
                  onPressed: _clearFilters,
                  icon: const Icon(Icons.clear_all, size: 18),
                  label: const Text('Clear active filters'),
                ),
              ] else ...[
                const SizedBox(height: 6),
                Text(
                  'As past pupils and current Waitaki students join, they will appear here.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.muted(context),
                    fontSize: AppFontSize.footnote,
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    final currentUserId = SupabaseService.currentUserId;
    final listPadding = EdgeInsets.all(Responsive.isMobile(context) ? 12 : 16);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 700;
        if (isWide) {
          // Responsive 2-column Results Grid
          return GridView.builder(
            padding: listPadding,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisExtent: 192,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
            ),
            itemCount: _oldBoys.length,
            itemBuilder: (context, index) => _buildCard(index, currentUserId),
          );
        }

        // Single Column Results List on narrow mobile & compact screens
        return ListView.builder(
          padding: listPadding,
          itemCount: _oldBoys.length,
          itemBuilder: (context, index) => _buildCard(index, currentUserId),
        );
      },
    );
  }

  Widget _buildCard(int index, String? currentUserId) {
    final profile = _oldBoys[index];
    final profileKey = profile.userId ?? profile.id;
    final isSelf = profileKey == currentUserId || profile.id == currentUserId;
    final conn = _myConnections[profileKey] ?? _myConnections[profile.id];
    final status = conn?.status ?? ConnectionStatus.none;
    final isIncoming = conn?.isIncomingFor(currentUserId) ?? false;

    return OldBoyCard(
      profile: profile,
      connectionStatus: status,
      isSelf: isSelf,
      isConnecting: _connectingIds.contains(profileKey),
      isIncomingRequest: isIncoming,
      isResponding: _respondingIds.contains(profileKey),
      onConnectPressed: () => _handleConnect(profile),
      onAcceptPressed: conn != null
          ? () => _handleRespond(profile, conn, ConnectionStatus.accepted)
          : null,
      onIgnorePressed: conn != null
          ? () => _handleRespond(profile, conn, ConnectionStatus.rejected)
          : null,
      onTapProfile: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => ProfileScreen(
              userId: profile.userId ?? profile.id,
              initialProfile: profile,
              initialConnection: conn,
            ),
          ),
        );
      },
    );
  }

  Widget _buildHouseFilterChip() {
    final hasSelection = _selectedHouse != null;
    return PopupMenuButton<String?>(
      tooltip: 'Filter by House',
      onSelected: (val) {
        setState(() {
          _selectedHouse = val;
        });
        _loadDirectory();
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem<String?>(
          value: null,
          child: Text('All Houses', style: TextStyle(fontWeight: FontWeight.bold)),
        ),
        const PopupMenuDivider(),
        ..._wbhsHouses.map(
          (house) => PopupMenuItem<String?>(
            value: house,
            child: Text('$house House'),
          ),
        ),
      ],
      child: _buildFilterBadge(
        icon: Icons.shield_outlined,
        label: _selectedHouse != null ? '$_selectedHouse House' : 'House',
        isActive: hasSelection,
      ),
    );
  }

  Widget _buildGradYearFilterChip() {
    final hasSelection = _selectedGradYear != null;
    return Tooltip(
      message: 'Filter by Graduation Year',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () async {
          final result = await DirectoryNumericFilterDialog.showGradYearPicker(
            context,
            currentValue: _selectedGradYear,
          );
          if (result == null) return;
          setState(() {
            _selectedGradYear = result.cleared ? null : result.value;
          });
          _loadDirectory();
        },
        child: _buildFilterBadge(
          icon: Icons.school_outlined,
          label:
              _selectedGradYear != null ? 'Class of $_selectedGradYear' : 'Grad Year',
          isActive: hasSelection,
        ),
      ),
    );
  }

  Widget _buildAgeFilterChip() {
    final hasSelection = _selectedAge != null;
    return Tooltip(
      message: 'Filter by Age',
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.lg),
        onTap: () async {
          final result = await DirectoryNumericFilterDialog.showAgePicker(
            context,
            currentValue: _selectedAge,
          );
          if (result == null) return;
          setState(() {
            _selectedAge = result.cleared ? null : result.value;
          });
          _loadDirectory();
        },
        child: _buildFilterBadge(
          icon: Icons.cake_outlined,
          label: _selectedAge != null ? 'Age: $_selectedAge' : 'Age',
          isActive: hasSelection,
        ),
      ),
    );
  }

  Widget _buildFilterBadge({
    required IconData icon,
    required String label,
    required bool isActive,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: isActive
            ? AppColors.brand(context).withValues(alpha: 0.12)
            : AppColors.card(context),
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(
          color: isActive ? AppColors.brand(context) : AppColors.line(context),
          width: isActive ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 15,
            color:
                isActive ? AppColors.brand(context) : AppColors.subtext(context),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: AppFontSize.footnote,
              fontWeight: isActive ? FontWeight.w700 : FontWeight.w500,
              color: isActive ? AppColors.brand(context) : AppColors.body(context),
            ),
          ),
          const SizedBox(width: 4),
          Icon(
            Icons.arrow_drop_down,
            size: 18,
            color: isActive ? AppColors.brand(context) : AppColors.muted(context),
          ),
        ],
      ),
    );
  }
}
