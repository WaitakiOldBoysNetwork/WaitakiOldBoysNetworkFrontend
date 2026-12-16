import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/connection.dart';
import '../models/profile.dart';
import 'supabase_service.dart';

class DirectoryService {
  SupabaseClient get _client => SupabaseService.client;

  /// Broadcasts connection state changes so badge counts and feed cards stay in sync.
  static final ValueNotifier<int> connectionsVersion = ValueNotifier<int>(0);

  static void notifyConnectionsChanged() {
    connectionsVersion.value++;
  }

  static bool isDuplicateConnectionError(Object error) {
    if (error is PostgrestException && error.code == '23505') {
      return true;
    }
    final msg = error.toString().toLowerCase();
    return msg.contains('23505') ||
        msg.contains('duplicate key') ||
        msg.contains('unique constraint');
  }

  // In-memory cache for connections to avoid multiple roundtrips per screen navigation
  static Map<String, Connection>? _cachedConnections;
  static String? _cachedUserId;
  static DateTime? _connectionsTimestamp;
  static const _connectionsCacheDuration = Duration(seconds: 60);

  static void invalidateConnectionsCache() {
    _cachedConnections = null;
    _cachedUserId = null;
    _connectionsTimestamp = null;
    notifyConnectionsChanged();
  }

  @visibleForTesting
  static String? get cachedUserId => _cachedUserId;

  @visibleForTesting
  static Map<String, Connection>? get cachedConnections => _cachedConnections;

  @visibleForTesting
  static void setCachedConnectionsForTest(Map<String, Connection>? connections, String? userId) {
    _cachedConnections = connections;
    _cachedUserId = userId;
    _connectionsTimestamp = DateTime.now();
  }

  /// Pure directory filter + sort helper so multi-field search and filters
  /// behave identically across server results and offline/widget tests.
  static List<Profile> filterDirectoryProfiles({
    required List<Profile> profiles,
    String? query,
    int? gradYear,
    String? house,
    int? age,
    String? city,
  }) {
    var filtered = profiles.where((p) => p.hasDisplayName).toList();

    if (gradYear != null) {
      filtered = filtered.where((p) => p.gradYear == gradYear).toList();
    }

    if (age != null) {
      filtered = filtered.where((p) => p.age == age).toList();
    }

    if (house != null && house.trim().isNotEmpty && house != 'All Houses') {
      final targetHouse = house.trim().toLowerCase();
      filtered = filtered.where((p) {
        final pHouse = (p.house ?? '').toLowerCase();
        return pHouse.contains(targetHouse);
      }).toList();
    }

    if (city != null && city.trim().isNotEmpty) {
      final targetCity = city.trim().toLowerCase();
      filtered = filtered.where((p) {
        final pCity = (p.city ?? '').toLowerCase();
        return pCity.contains(targetCity);
      }).toList();
    }

    if (query != null && query.trim().isNotEmpty) {
      final tokens = query
          .trim()
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .where((t) => t.isNotEmpty)
          .toList();

      filtered = filtered.where((p) {
        final haystack = [
          p.fullName,
          p.firstName ?? '',
          p.lastName ?? '',
          p.headline ?? '',
          p.company ?? '',
          p.house ?? '',
          p.industry ?? '',
          p.city ?? '',
        ].join(' ').toLowerCase();

        return tokens.every(haystack.contains);
      }).toList();
    }

    // Sort: profiles with registered accounts first, then alphabetically
    filtered.sort((a, b) {
      final aHasUser = a.isRegisteredAccount;
      final bHasUser = b.isRegisteredAccount;
      if (aHasUser && !bHasUser) return -1;
      if (!aHasUser && bHasUser) return 1;
      return a.fullName.toLowerCase().compareTo(b.fullName.toLowerCase());
    });

    return filtered;
  }

  /// Searches Old Boys across both registered accounts and imported records
  Future<List<Profile>> searchOldBoys({
    String? query,
    int? gradYear,
    String? house,
    int? age,
    String? city,
    int limit = 60,
  }) async {
    if (!SupabaseService.isInitialized) return [];
    var req = _client.from('member_profiles').select('*');

    if (gradYear != null) {
      req = req.or('grad_year.eq.$gradYear,"Year left School".eq.$gradYear');
    }

    if (age != null) {
      req = req.eq('age', age);
    }

    if (city != null && city.trim().isNotEmpty) {
      final c = city.trim();
      req = req.or('city.ilike.%$c%,Region.ilike.%$c%');
    }

    if (house != null && house.trim().isNotEmpty && house != 'All Houses') {
      final h = house.trim();
      req = req.or('house.ilike.%$h%,House.ilike.%$h%');
    }

    if (query != null && query.trim().isNotEmpty) {
      final q = query.trim();
      req = req.or(
        'first_name.ilike.%$q%,last_name.ilike.%$q%,headline.ilike.%$q%,house.ilike.%$q%,industry.ilike.%$q%,city.ilike.%$q%,company.ilike.%$q%,Name.ilike.%$q%,House.ilike.%$q%,Industry.ilike.%$q%,Region.ilike.%$q%',
      );
    }

    final raw = await req.limit(limit);
    final profiles = raw.map<Profile>((j) => Profile.fromJson(j)).toList();

    return filterDirectoryProfiles(
      profiles: profiles,
      query: query,
      gradYear: gradYear,
      house: house,
      age: age,
      city: city,
    );
  }

  /// Alias for backward compatibility
  Future<List<Profile>> searchAlumni({
    String? query,
    int? gradYear,
    String? house,
    int? age,
    String? city,
    int limit = 60,
  }) =>
      searchOldBoys(
        query: query,
        gradYear: gradYear,
        house: house,
        age: age,
        city: city,
        limit: limit,
      );

  Future<Map<String, Profile>> _fetchProfilesByIds(Iterable<String> ids) async {
    final uniqueIds = ids
        .map((id) => id.trim())
        .where((id) => id.isNotEmpty)
        .toSet()
        .toList();
    if (uniqueIds.isEmpty || !SupabaseService.isInitialized) return {};

    final profileMap = <String, Profile>{};
    try {
      final firstPass = await _client
          .from('member_profiles')
          .select('*')
          .filter('id', 'in', uniqueIds);
      for (final p in firstPass) {
        final profile = Profile.fromJson(p);
        profileMap[profile.id] = profile;
        if (profile.userId != null && profile.userId!.trim().isNotEmpty) {
          profileMap[profile.userId!] = profile;
        }
      }
    } catch (_) {}

    final unresolvedIds =
        uniqueIds.where((id) => !profileMap.containsKey(id)).toList();
    if (unresolvedIds.isNotEmpty) {
      try {
        final secondPass = await _client
            .from('member_profiles')
            .select('*')
            .filter('user_id', 'in', unresolvedIds);
        for (final p in secondPass) {
          final profile = Profile.fromJson(p);
          profileMap[profile.id] = profile;
          if (profile.userId != null && profile.userId!.trim().isNotEmpty) {
            profileMap[profile.userId!] = profile;
          }
        }
      } catch (_) {}
    }

    return profileMap;
  }

  Future<Map<String, Connection>> getMyConnections({
    bool forceRefresh = false,
  }) async {
    if (!SupabaseService.isInitialized) return {};
    final userId = SupabaseService.currentUserId;
    if (userId == null) return {};

    if (!forceRefresh &&
        _cachedConnections != null &&
        _cachedUserId == userId &&
        _connectionsTimestamp != null &&
        DateTime.now().difference(_connectionsTimestamp!) <
            _connectionsCacheDuration) {
      return _cachedConnections!;
    }

    final raw = await _client
        .from('connections')
        .select('id, requester_id, recipient_id, status, created_at, updated_at')
        .or('requester_id.eq.$userId,recipient_id.eq.$userId');

    final parsed = raw.map<Connection>((item) => Connection.fromJson(item)).toList();
    final otherIds = parsed.map((c) => c.otherUserIdFor(userId));
    final profileMap = await _fetchProfilesByIds(otherIds);

    final map = <String, Connection>{};
    for (final conn in parsed) {
      final otherId = conn.otherUserIdFor(userId);
      final otherProfile = profileMap[otherId];
      final hydrated = Connection(
        id: conn.id,
        requesterId: conn.requesterId,
        recipientId: conn.recipientId,
        status: conn.status,
        createdAt: conn.createdAt,
        updatedAt: conn.updatedAt,
        requester: conn.requesterId == otherId ? otherProfile : conn.requester,
        recipient: conn.recipientId == otherId ? otherProfile : conn.recipient,
      );
      map[otherId] = hydrated;
    }
    _cachedConnections = map;
    _cachedUserId = userId;
    _connectionsTimestamp = DateTime.now();
    return map;
  }

  /// Lightweight count query specifically for navigation badge.
  /// Lets transient network errors propagate so callers keep existing counts.
  Future<int> getPendingRequestCount() async {
    if (!SupabaseService.isInitialized) return 0;
    final userId = SupabaseService.currentUserId;
    if (userId == null) return 0;

    final raw = await _client
        .from('connections')
        .select('id')
        .eq('recipient_id', userId)
        .eq('status', 'pending');
    return raw.length;
  }

  Future<List<Connection>> getPendingRequestsForMe() async {
    if (!SupabaseService.isInitialized) return [];
    final userId = SupabaseService.currentUserId;
    if (userId == null) return [];

    final raw = await _client
        .from('connections')
        .select('id, requester_id, recipient_id, status, created_at, updated_at')
        .eq('recipient_id', userId)
        .eq('status', 'pending');

    if (raw.isEmpty) return [];

    final parsed = raw.map<Connection>((json) => Connection.fromJson(json)).toList();
    final requesterIds = parsed
        .map((c) => c.requesterId)
        .where((id) => id.isNotEmpty);
    final profileMap = await _fetchProfilesByIds(requesterIds);

    return parsed.map<Connection>((conn) {
      final requester = profileMap[conn.requesterId];
      return Connection(
        id: conn.id,
        requesterId: conn.requesterId,
        recipientId: conn.recipientId,
        status: conn.status,
        createdAt: conn.createdAt,
        updatedAt: conn.updatedAt,
        requester: requester,
      );
    }).toList();
  }

  Future<void> sendConnectionRequest(String recipientId) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) throw Exception('Must be logged in to connect');

    await _client.from('connections').insert({
      'requester_id': userId,
      'recipient_id': recipientId,
      'status': 'pending',
    });
    invalidateConnectionsCache();
  }

  Future<void> respondToConnectionRequest({
    required String connectionId,
    required ConnectionStatus status,
  }) async {
    await _client.from('connections').update({
      'status': status.toDbString(),
      'updated_at': DateTime.now().toIso8601String(),
    }).eq('id', connectionId);
    invalidateConnectionsCache();
  }

  /// Removes an accepted connection or cancels an outgoing pending request.
  Future<void> removeConnection(String connectionId) async {
    final userId = SupabaseService.currentUserId;
    if (userId == null) throw Exception('Must be logged in to update connections');

    await _client.from('connections').delete().eq('id', connectionId);
    invalidateConnectionsCache();
  }
}
