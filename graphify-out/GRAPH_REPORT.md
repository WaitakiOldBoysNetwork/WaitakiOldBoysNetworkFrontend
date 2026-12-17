# Graph Report - WaitakiOldBoysNetworkFrontend  (2026-12-17)

## Corpus Check
- 169 files · ~79,894 words
- Verdict: corpus is large enough that graph structure adds value.
- Unclassified: 56 file(s) not represented in the graph (top: .xcconfig 8, (none) 7, .xml 7)
- WARNING: 56 of 225 files seen (25%) have no supported extractor and are missing from this graph entirely. It may look complete while representing only part of the codebase.

## Summary
- 1667 nodes · 2325 edges · 85 communities (69 shown, 16 thin omitted)
- Extraction: 97% EXTRACTED · 3% INFERRED · 0% AMBIGUOUS · INFERRED: 71 edges (avg confidence: 0.9)
- Token cost: 191,071 input · 0 output

## Community Hubs (Navigation)
- Edit Profile Screen
- Feed Screen
- App Color Palette
- README and Web App Docs
- Apple Platform Runners
- Home Navigation Shell
- Onboarding Screen
- Linux Runner and Build
- Onboarding Wizard
- Post Card Widget
- OTP Verification and Routing
- Directory Screen
- Profile Screen
- Connections Screen
- Onboarding Flow Screen
- Create Post Dialog
- Create Post Screen
- Profile Model
- Stock Flutter App Icons
- Unified Auth Service
- Auth Service
- Pubspec Dependencies
- Profile Service
- Web Deploy Workflow
- Directory Numeric Filter
- Directory Service and Cache
- Auth Screen
- Auth Gate
- Member Cards
- Unified Auth Screen
- Agent Workflow Docs
- Feed Service
- Comments Sheet
- Windows Flutter Window
- Feed and Directory Tests
- Theme Service
- Connection Model
- Desktop Header
- Legal and Shared Widgets
- Auth State Model
- Stateful Widget Bases
- Old Boy Card
- Win32 Window Class
- Post Composer Helpers
- Navigation and Theme Tests
- Responsive Breakpoints
- Win32 Window Lifecycle
- Windows Entry and Utils
- Post Model
- Auth Widget Tests
- Profile and Onboarding Tests
- Win32 Geometry and Theme
- School Notice Model
- Supabase Config
- Supabase Service
- App Entry Point
- Post Comment Model
- Screen Route Navigation
- Delete Account Dialog
- Post and Profile Tests
- Config and Auth Tests
- Windows CMake Build
- Win32 Message Handling
- Network Screen Tests
- Windows Plugin Registration
- Snackbar Helper
- App Theme
- Error Formatter
- Dart Analysis Options
- Date Formatter
- Test Cache Hooks
- Responsive Layout Tests
- Android Main Activity
- Change Notifier Services
- iOS Launch Images
- iOS Launch Assets README
- Feed Screen State
- Edit Profile State
- Network Crest Logo

## God Nodes (most connected - your core abstractions)
1. `_` - 31 edges
2. `Win32Window` - 27 edges
3. `Waitaki Old Boys' Network README` - 24 edges
4. `Profile` - 17 edges
5. `iOS app icon 1024x1024@1x: stock Flutter logo (1024x1024)` - 17 edges
6. `FlutterWindow` - 12 edges
7. `Waitaki Old Boys' Network App` - 12 edges
8. `dependencies` - 11 edges
9. `Numbered Supabase Migrations (01-12)` - 10 edges
10. `WindowClassRegistrar` - 8 edges

## Surprising Connections (you probably didn't know these)
- `Auth & Session Gate` --references--> `AuthGate`  [EXTRACTED]
  README.md → lib/screens/auth/auth_gate.dart
- `Old Boys Directory` --references--> `DirectoryScreen`  [EXTRACTED]
  README.md → lib/screens/directory/directory_screen.dart
- `Old Boys Feed` --references--> `FeedScreen`  [EXTRACTED]
  README.md → lib/screens/feed/feed_screen.dart
- `My Network (Connections)` --references--> `ConnectionsScreen`  [EXTRACTED]
  README.md → lib/screens/network/connections_screen.dart
- `My Profile` --references--> `ProfileScreen`  [EXTRACTED]
  README.md → lib/screens/profile/profile_screen.dart

## Import Cycles
- None detected.

## Hyperedges (group relationships)
- **Supabase Member Data Protection** — readme_publishable_key, readme_secret_key, readme_row_level_security, readme_member_profiles, readme_numbered_migrations [INFERRED 0.85]
- **Canonical Triage Roles** — docs_agents_triage_labels_needs_triage, docs_agents_triage_labels_needs_info, docs_agents_triage_labels_ready_for_agent, docs_agents_triage_labels_ready_for_human, docs_agents_triage_labels_wontfix [EXTRACTED 1.00]
- **Stock Flutter logo app icons across platforms** — android_app_src_main_res_mipmap_xxxhdpi_ic_launcher, ios_runner_assets_xcassets_appicon_appiconset_icon_app_1024x1024_1x, macos_runner_assets_xcassets_appicon_appiconset_app_icon_1024, web_icons_icon_512, web_icons_icon_maskable_512, web_favicon [INFERRED 0.95]
- **iOS blank launch image set** — ios_runner_assets_xcassets_launchimage_imageset_launchimage, ios_runner_assets_xcassets_launchimage_imageset_launchimage_2x, ios_runner_assets_xcassets_launchimage_imageset_launchimage_3x [INFERRED 0.95]

## Communities (85 total, 16 thin omitted)

### Community 0 - "Edit Profile Screen"
Cohesion: 0.03
Nodes (61): _ageController, _allControllers, _bannerUrl, _bioController, build, _buildResponsiveFieldPair, _cityController, _commonIndustries (+53 more)

### Community 1 - "Feed Screen"
Cohesion: 0.04
Nodes (51): _allSuggestedCandidates, build, _buildComposerQuickActions, _buildDesktopComposerCard, _buildDesktopFooter, _buildEmptyFeedCard, _buildErrorView, _buildHeritageLinksCard (+43 more)

### Community 2 - "App Color Palette"
Cohesion: 0.04
Nodes (49): AppColors, background, bg, body, border, borderDarker, brand, brandLink (+41 more)

### Community 3 - "README and Web App Docs"
Cohesion: 0.08
Nodes (46): UX Tester Dave Agent, Auditor's Report Artifact, Dave Persona (52, Non-Tech-Savvy), Dave Usability Evaluation Criteria, anonKey, SupabaseConfig, Waitaki Old Boys' Network README, Pre-imported Record Account Linking (+38 more)

### Community 4 - "Apple Platform Runners"
Cohesion: 0.05
Nodes (18): app_links, Cocoa, file_selector_macos, Flutter, FlutterMacOS, Foundation, AppDelegate, SceneDelegate (+10 more)

### Community 5 - "Home Navigation Shell"
Cohesion: 0.05
Nodes (38): _authService, build, _buildAccountMenuButton, _buildAccountMenuItems, _buildIncompleteOnboardingBanner, _buildMobileFeedAppBar, _buildNavItem, _buildSidebar (+30 more)

### Community 6 - "Onboarding Screen"
Cohesion: 0.05
Nodes (41): _avatarUrl, _bioController, build, _buildQuickYearChip, _buildStep1Heritage, _buildStep2LocationAndJob, _buildStep3StoryAndPhoto, _buildStepPill (+33 more)

### Community 7 - "Linux Runner and Build"
Cohesion: 0.07
Nodes (23): Linux Project CMake Build, APPLY_STANDARD_SETTINGS (Linux), Linux Install Bundle, waitaki_network Linux Executable, Linux Flutter-Level CMake Build, flutter Interface Library (Linux), flutter_assemble Target (Linux), GTK 3 System Dependency (+15 more)

### Community 8 - "Onboarding Wizard"
Cohesion: 0.05
Nodes (37): _ageController, _authService, backButtonLabel, build, _buildFirstNameField, _buildHeader, _buildInputDecoration, _buildLastNameField (+29 more)

### Community 9 - "Post Card Widget"
Cohesion: 0.05
Nodes (34): PostComment, build, _buildCommentItem, _commentController, _commentError, _comments, _commentsCount, _confirmAndDeletePost (+26 more)

### Community 10 - "OTP Verification and Routing"
Cohesion: 0.05
Nodes (22): AppRouter, rootNavigatorKey, _routeGuard, router, _authService, build, _controllers, createState (+14 more)

### Community 11 - "Directory Screen"
Cohesion: 0.05
Nodes (34): appBarActions, build, _buildAgeFilterChip, _buildFilterBadge, _buildGradYearFilterChip, _buildHouseFilterChip, _buildResultsView, _clearFilters (+26 more)

### Community 12 - "Profile Screen"
Cohesion: 0.06
Nodes (35): _authService, _buildInfoRow, _buildOtherUserActionButton, _buildProfileDetailsCard, _connection, _connectionStatus, createState, currentUserIdOverride (+27 more)

### Community 13 - "Connections Screen"
Cohesion: 0.06
Nodes (34): _acceptedConnections, appBarActions, build, _buildAvatar, _buildConnectedActions, _buildConnectionsTab, _buildMemberSummary, _buildPendingTab (+26 more)

### Community 14 - "Onboarding Flow Screen"
Cohesion: 0.06
Nodes (31): _authService, _avatarPresets, build, _buildPermissionCard, _buildStep1ProfileBasics, _buildStep2Interests, _buildStep3Permissions, _completeFlow (+23 more)

### Community 15 - "Create Post Dialog"
Cohesion: 0.06
Nodes (30): build, _contentController, CreatePostDialog, _CreatePostDialogState, createState, _currentProfile, dispose, _errorMessage (+22 more)

### Community 16 - "Create Post Screen"
Cohesion: 0.06
Nodes (29): build, _contentController, CreatePostScreen, _CreatePostScreenState, createState, _currentProfile, dispose, _errorMessage (+21 more)

### Community 17 - "Profile Model"
Cohesion: 0.06
Nodes (32): age, avatarUrl, bannerUrl, bio, canShareEmail, canSharePhone, city, company (+24 more)

### Community 18 - "Stock Flutter App Icons"
Cohesion: 0.06
Nodes (32): Android launcher icon mipmap-hdpi: stock Flutter logo (72x72), Android launcher icon mipmap-mdpi: stock Flutter logo (48x48), Android launcher icon mipmap-xhdpi: stock Flutter logo (96x96), Android launcher icon mipmap-xxhdpi: stock Flutter logo (144x144), Android launcher icon mipmap-xxxhdpi: stock Flutter logo (192x192), iOS app icon 1024x1024@1x: stock Flutter logo (1024x1024), iOS app icon 20x20@1x: stock Flutter logo (20x20), iOS app icon 20x20@2x: stock Flutter logo (40x40) (+24 more)

### Community 19 - "Unified Auth Service"
Cohesion: 0.06
Nodes (26): ProfileService, _authService, _checkNeedsOnboarding, _client, completeOnboarding, _countdownTimer, dispose, _formatErrorMessage (+18 more)

### Community 20 - "Auth Service"
Cohesion: 0.06
Nodes (25): AccountStatusResult, AuthService, authStateChanges, checkAccountAndOnboardingStatus, checkEmailExists, checkOnboardingCompleted, _client, currentUser (+17 more)

### Community 21 - "Pubspec Dependencies"
Cohesion: 0.06
Nodes (30): dependencies, cached_network_image, cupertino_icons, flutter, go_router, google_fonts, image_picker, intl (+22 more)

### Community 22 - "Profile Service"
Cohesion: 0.07
Nodes (26): _cachedCurrentProfile, _cacheDuration, _cachedUserId, _cacheTimestamp, _client, completeOnboarding, deleteAccount, getCurrentProfile (+18 more)

### Community 23 - "Web Deploy Workflow"
Cohesion: 0.07
Nodes (27): concurrency, cancel-in-progress, group, environment, runs-on, steps, name, url (+19 more)

### Community 24 - "Directory Numeric Filter"
Cohesion: 0.08
Nodes (25): _, build, cleared, clearLabel, createState, currentValue, DirectoryNumericFilterDialog, _DirectoryNumericFilterDialogState (+17 more)

### Community 25 - "Directory Service and Cache"
Cohesion: 0.08
Nodes (20): _cachedConnections, _cachedUserId, _client, _connectionsCacheDuration, _connectionsTimestamp, connectionsVersion, DirectoryService, _fetchProfilesByIds (+12 more)

### Community 26 - "Auth Screen"
Cohesion: 0.08
Nodes (23): _authService, build, _buildStepRow, createState, dispose, email, _formKey, _handleForgotPassword (+15 more)

### Community 27 - "Auth Gate"
Cohesion: 0.09
Nodes (16): _authSubscription, _backfillProfileIfNeeded, build, createState, _currentUserId, dispose, _handleAuthEvent, _handleOnboardingVersionChanged (+8 more)

### Community 28 - "Member Cards"
Cohesion: 0.10
Nodes (17): ConnectionStatus, build, _buildActionButton, connectionStatus, isConnecting, isSelf, onConnectPressed, onTapProfile (+9 more)

### Community 29 - "Unified Auth Screen"
Cohesion: 0.09
Nodes (17): _authService, build, createState, dispose, _formKey, _handleForgotPassword, _handleMagicLink, _handlePasswordLogin (+9 more)

### Community 30 - "Agent Workflow Docs"
Cohesion: 0.16
Nodes (20): CLAUDE.md Agent Skills Config, Domain Docs Guide, Architecture Decision Records (docs/adr), /domain-modeling Skill, GLOSSARY-MAP.md (Multi-Context Index), GLOSSARY.md (Domain Vocabulary), Issue Tracker Guide (GitHub), Frontier Query (+12 more)

### Community 31 - "Feed Service"
Cohesion: 0.10
Nodes (13): addComment, _authorCache, authorCacheSize, clearCache, _client, createPost, deletePost, FeedService (+5 more)

### Community 32 - "Comments Sheet"
Cohesion: 0.11
Nodes (17): build, _commentController, _commentError, _comments, CommentsSheet, _CommentsSheetState, createState, dispose (+9 more)

### Community 33 - "Windows Flutter Window"
Cohesion: 0.11
Nodes (6): FlutterWindow::OnDestroy(), FlutterWindow, flutter_controller_, FlutterWindow::FlutterWindow(), project_, Win32Window::OnDestroy()

### Community 34 - "Feed and Directory Tests"
Cohesion: 0.12
Nodes (6): main, _wrapForTest, main, _wrap, main, _wrap

### Community 35 - "Theme Service"
Cohesion: 0.11
Nodes (13): cycleTextScale, _instance, isDark, loadSavedTheme, _prefsKey, setTextScale, setThemeMode, _textScaleFactor (+5 more)

### Community 36 - "Connection Model"
Cohesion: 0.11
Nodes (17): Connection, createdAt, fromJson, fromString, id, isIncomingFor, isOutgoingFor, none (+9 more)

### Community 37 - "Desktop Header"
Cohesion: 0.11
Nodes (16): _authService, build, _buildNavItem, createState, currentIndex, currentProfile, DesktopHeader, _DesktopHeaderState (+8 more)

### Community 38 - "Legal and Shared Widgets"
Cohesion: 0.13
Nodes (12): EmailConfirmationDialog, AlumniCard, OldBoyGridCard, ComposerErrorBanner, build, _buildLegalHeader, _buildSection, LegalLinksFooter (+4 more)

### Community 39 - "Auth State Model"
Cohesion: 0.12
Nodes (15): canResendOtp, copyWith, email, errorMessage, isAuthenticated, isEmailMode, isLoading, isOtpSent (+7 more)

### Community 40 - "Stateful Widget Bases"
Cohesion: 0.16
Nodes (14): AuthGate, _AuthGateState, AuthScreen, _AuthScreenState, MagicLinkConfirmationDialog, _MagicLinkConfirmationDialogState, UnifiedAuthScreen, _UnifiedAuthScreenState (+6 more)

### Community 41 - "Old Boy Card"
Cohesion: 0.12
Nodes (16): AlumniCard, build, _buildActionButton, _buildAvatar, _buildDetails, connectionStatus, isConnecting, isIncomingRequest (+8 more)

### Community 42 - "Win32 Window Class"
Cohesion: 0.14
Nodes (6): Win32Window::GetClientArea(), Win32Window::Show(), EnableNonClientDpiScaling, WindowClassRegistrar, class_registered_, instance_

### Community 43 - "Post Composer Helpers"
Cohesion: 0.12
Nodes (14): achievementTag, build, buildFinalPostContent, confirmDiscardDraft, containsHashtag, hintTextForPreset, initialContentForPreset, message (+6 more)

### Community 44 - "Navigation and Theme Tests"
Cohesion: 0.17
Nodes (3): main, main, main

### Community 45 - "Responsive Breakpoints"
Cohesion: 0.13
Nodes (12): isDesktop, isDesktopWidth, isMobile, isMobileWidth, isTablet, isTabletWidth, layoutOf, mobileBreakpoint (+4 more)

### Community 46 - "Win32 Window Lifecycle"
Cohesion: 0.17
Nodes (7): FlutterWindow::OnCreate(), Win32Window::Destroy(), Win32Window::OnCreate(), Win32Window, child_content_, quit_on_close_, window_handle_

### Community 47 - "Windows Entry and Utils"
Cohesion: 0.18
Nodes (4): wWinMain(), CreateAndAttachConsole(), GetCommandLineArguments(), Utf8FromUtf16()

### Community 48 - "Post Model"
Cohesion: 0.14
Nodes (13): author, authorId, commentsCount, content, copyWith, createdAt, fromJson, id (+5 more)

### Community 49 - "Auth Widget Tests"
Cohesion: 0.15
Nodes (3): main, main, main

### Community 50 - "Profile and Onboarding Tests"
Cohesion: 0.16
Nodes (5): main, testProfile, main, main, _wrap

### Community 51 - "Win32 Geometry and Theme"
Cohesion: 0.14
Nodes (8): Scale(), Point, x, y, Size, height, width, Win32Window::Win32Window()

### Community 52 - "School Notice Model"
Cohesion: 0.15
Nodes (11): badge, defaultNotices, fromJson, id, imageUrl, publishedAt, SchoolNotice, snippet (+3 more)

### Community 53 - "Supabase Config"
Cohesion: 0.15
Nodes (11): avatarFolder, bannerFolder, _defaultPublishableKey, _defaultUrl, isWeb, postFolder, productionWebUrl, publishableKey (+3 more)

### Community 54 - "Supabase Service"
Cohesion: 0.17
Nodes (6): client, currentUser, currentUserId, initialize, isAuthenticated, SupabaseService

### Community 55 - "App Entry Point"
Cohesion: 0.20
Nodes (5): build, initialize, main, WaitakiAlumniApp, WaitakiOldBoysApp

### Community 57 - "Post Comment Model"
Cohesion: 0.18
Nodes (9): author, content, createdAt, fromJson, id, postId, toJson, userId (+1 more)

### Community 58 - "Screen Route Navigation"
Cohesion: 0.18
Nodes (10): _handleIdentifierContinue, _handleIdentifierContinue, _buildCard, _buildMobileSuggestionsStrip, _buildSuggestionItem, _navigateToAuthorProfile, _resumeOnboarding, show (+2 more)

### Community 59 - "Delete Account Dialog"
Cohesion: 0.22
Nodes (8): build, _confirmController, createState, DeleteAccountDialog, _DeleteAccountDialogState, dispose, _isConfirmed, show

### Community 60 - "Post and Profile Tests"
Cohesion: 0.22
Nodes (3): main, main, main

### Community 62 - "Windows CMake Build"
Cohesion: 0.51
Nodes (10): Windows Project CMake Build, APPLY_STANDARD_SETTINGS (Windows), Windows Install Bundle, waitaki_network Windows Executable, Windows Flutter-Level CMake Build, flutter Interface Library (Windows), flutter_assemble Target (Windows), flutter_wrapper_app Static Library (+2 more)

### Community 64 - "Network Screen Tests"
Cohesion: 0.22
Nodes (7): arthurProfile, grantProfile, hamishProfile, main, tamaProfile, wiremuUid, _wrap

### Community 66 - "Snackbar Helper"
Cohesion: 0.29
Nodes (5): _show, showError, showInfo, showSuccess, SnackbarHelper

### Community 67 - "App Theme"
Cohesion: 0.29
Nodes (4): AppTheme, _buildTextTheme, fontFamily, fontFamilyFallback

### Community 68 - "Error Formatter"
Cohesion: 0.29
Nodes (6): ErrorFormatter, friendlyMessage, _isNetworkError, networkUnavailableMessage, permissionDeniedMessage, sessionExpiredMessage

### Community 69 - "Dart Analysis Options"
Cohesion: 0.33
Nodes (5): analyzer, exclude, include, linter, rules

### Community 70 - "Date Formatter"
Cohesion: 0.33
Nodes (4): DateFormatter, formatGradYear, shortGradYear, timeAgo

### Community 71 - "Test Cache Hooks"
Cohesion: 0.40
Nodes (4): setCachedConnectionsForTest, setCachedAuthorForTest, setCachedProfileForTest, resetForTest

### Community 75 - "iOS Launch Images"
Cohesion: 0.67
Nodes (3): iOS launch image LaunchImage.png: blank 1x1 transparent placeholder, iOS launch image LaunchImage@2x.png: blank 1x1 transparent placeholder, iOS launch image LaunchImage@3x.png: blank 1x1 transparent placeholder

## Knowledge Gaps
- **1014 isolated node(s):** `AppColors`, `navyPrimary`, `navyDark`, `navyLight`, `navyMuted` (+1009 more)
  These have ≤1 connection - possible missing edges or undocumented components. (Counts symbols only; 1217 node(s) total have ≤1 connection when file, concept and rationale nodes are included.)
- **16 thin communities (<3 nodes) omitted from report** — run `graphify query` to explore isolated nodes.

## Suggested Questions
_Questions this graph is uniquely positioned to answer:_

- **Why does `Waitaki Old Boys' Network App` connect `README and Web App Docs` to `Windows CMake Build`, `Linux Runner and Build`?**
  _High betweenness centrality (0.073) - this node is a cross-community bridge._
- **What connects `AppColors`, `navyPrimary`, `navyDark` to the rest of the system?**
  _1014 weakly-connected nodes found - possible documentation gaps or missing edges._
- **Should `Edit Profile Screen` be split into smaller, more focused modules?**
  _Cohesion score 0.03125 - nodes in this community are weakly interconnected._
- **Why does `Win32Window` connect `Win32 Window Lifecycle` to `Windows Flutter Window`, `Win32 Window Class`, `Win32 Geometry and Theme`, `Windows Runner Headers`, `Win32 Message Handling`?**
  _High betweenness centrality (0.052) - this node is a cross-community bridge._
- **Should `Feed Screen` be split into smaller, more focused modules?**
  _Cohesion score 0.03508771929824561 - nodes in this community are weakly interconnected._
- **Why does `waitaki_network Linux Executable` connect `Linux Runner and Build` to `README and Web App Docs`?**
  _High betweenness centrality (0.037) - this node is a cross-community bridge._
- **Should `App Color Palette` be split into smaller, more focused modules?**
  _Cohesion score 0.0392156862745098 - nodes in this community are weakly interconnected._