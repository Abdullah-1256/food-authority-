import 'dart:async';
import 'package:flutter/material.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'package:geolocator/geolocator.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../data/models/audit_models.dart';
import '../../../data/remote/api_service.dart';
import '../../../data/local/database_helper.dart';
import '../../../data/local/local_data_source.dart';
import '../../../core/services/sync_service.dart';
import '../../widgets/common_widgets.dart';
import '../camera/camera_screen.dart';
import '../camera/qr_scanner_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final _apiService = ApiService();
  List<AuditSubmission> _recentAudits = [];
  List<AuditScheme> _availableSchemes = [];

  int _pendingAuditCount = 0;

  // Settings state
  bool _notificationsEnabled = true;
  bool _isOffline = false;
  bool _manualOfflineOverride =
      false; // true when user manually toggled offline
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _loadData();
    _loadSettingsPrefs();
    _initConnectivityListener();
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    super.dispose();
  }

  /// Load saved notification preference from SharedPreferences
  Future<void> _loadSettingsPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
        _manualOfflineOverride =
            prefs.getBool('manual_offline_override') ?? false;
      });
    }
  }

  /// Listen for connectivity changes and auto-toggle offline mode
  void _initConnectivityListener() {
    // Check initial connectivity
    Connectivity().checkConnectivity().then((results) {
      _handleConnectivityChange(results);
    });

    // Listen for changes
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((
      results,
    ) {
      _handleConnectivityChange(results);
    });
  }

  void _handleConnectivityChange(List<ConnectivityResult> results) {
    final hasConnection = results.any((r) => r != ConnectivityResult.none);
    debugPrint('Connectivity changed: $results, hasConnection: $hasConnection');

    if (mounted) {
      setState(() {
        if (!hasConnection) {
          // No internet → force offline mode ON
          _isOffline = true;
        } else if (!_manualOfflineOverride) {
          // Internet restored & user didn't manually enable offline → turn OFF
          _isOffline = false;
        }
        // If user manually turned on offline mode, we keep it on even with internet
      });

      // Show a snackbar when connectivity changes
      if (!hasConnection) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.wifi_off, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('No internet connection — Offline mode activated'),
              ],
            ),
            backgroundColor: AppColors.warning,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      } else if (!_manualOfflineOverride && _isOffline == false) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.wifi, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('Back online'),
              ],
            ),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
            ),
            duration: const Duration(seconds: 2),
          ),
        );

        // Trigger sync of pending audits when connection is restored
        debugPrint('Connection restored, triggering audit sync');
        _syncPendingAudits();
      }
    }
  }

  Future<void> _syncPendingAudits() async {
    try {
      final dbHelper = DatabaseHelper();
      final localDataSource = LocalDataSource(dbHelper);
      final apiService = ApiService();
      final syncService = SyncService(localDataSource, apiService);

      await syncService.syncUnsyncedAuditSubmissions();

      // Check if there were any pending audits synced
      final remainingPending = await localDataSource
          .getUnsyncedAuditSubmissions();
      if (remainingPending.isEmpty) {
        // All synced successfully
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.cloud_done, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Text('All offline audits synced successfully'),
                ],
              ),
              backgroundColor: AppColors.success,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }

      // Reload data to update UI
      _loadData();
    } catch (e) {
      debugPrint('Error syncing pending audits: $e');
    }
  }

  /// Toggle notifications and persist
  Future<void> _toggleNotifications(bool value) async {
    setState(() => _notificationsEnabled = value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notifications_enabled', value);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                value ? Icons.notifications_active : Icons.notifications_off,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(value ? 'Notifications enabled' : 'Notifications disabled'),
            ],
          ),
          backgroundColor: value ? AppColors.success : AppColors.textSecondary,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  /// Toggle offline mode manually
  Future<void> _toggleOfflineMode(bool value) async {
    // Check if we actually have connectivity before allowing user to disable offline
    if (!value) {
      final results = await Connectivity().checkConnectivity();
      final hasConnection = results.any((r) => r != ConnectivityResult.none);
      if (!hasConnection) {
        // Can't disable offline mode without internet
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.wifi_off, color: Colors.white, size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Cannot disable offline mode — no internet connection',
                    ),
                  ),
                ],
              ),
              backgroundColor: AppColors.error,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
        return;
      }
    }

    setState(() {
      _isOffline = value;
      _manualOfflineOverride = value;
    });

    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('manual_offline_override', value);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                value ? Icons.cloud_off : Icons.cloud_done,
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(value ? 'Offline mode enabled' : 'Online mode restored'),
            ],
          ),
          backgroundColor: value ? AppColors.warning : AppColors.success,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  Future<void> _loadData() async {
    try {
      final audits = await _apiService.homeGetRecentAudits();
      final schemes = await _apiService.homeGetActiveSchemes();
      final pendingCount = await _getPendingAuditCount();
      if (mounted) {
        setState(() {
          _recentAudits = audits;
          _availableSchemes = schemes;
          _pendingAuditCount = pendingCount;
        });
      }
    } on AuthException catch (authError) {
      if (authError.message.contains('bad_jwt') ||
          authError.message.contains('expired')) {
        // Token expired, sign out and go to login
        final client = Supabase.instance.client;
        await client.auth.signOut();
        if (mounted) {
          Navigator.pushNamedAndRemoveUntil(
            context,
            '/login',
            (route) => false,
          );
        }
        return;
      } else {
        // Handle other auth errors, perhaps show error
        debugPrint('Auth error in _loadData: $authError');
      }
    } catch (e) {
      // Handle other errors
      debugPrint('Error in _loadData: $e');
    }

    // Check for pending audits and try to sync them
    _checkAndSyncPendingAudits();
  }

  Future<void> _checkAndSyncPendingAudits() async {
    try {
      final dbHelper = DatabaseHelper();
      final localDataSource = LocalDataSource(dbHelper);
      final pendingAudits = await localDataSource.getUnsyncedAuditSubmissions();

      debugPrint('Found ${pendingAudits.length} pending audits on app start');

      if (pendingAudits.isNotEmpty) {
        // Check connectivity and sync if online
        final connectivityResult = await Connectivity().checkConnectivity();
        final isOnline = connectivityResult.any(
          (r) => r != ConnectivityResult.none,
        );

        if (isOnline) {
          debugPrint('Online, syncing pending audits');
          final apiService = ApiService();
          final syncService = SyncService(localDataSource, apiService);
          await syncService.syncUnsyncedAuditSubmissions();
          // Reload data after sync
          _loadData();
        } else {
          debugPrint('Offline, cannot sync pending audits');
        }
      }
    } catch (e) {
      debugPrint('Error checking pending audits: $e');
    }
  }

  Future<int> _getPendingAuditCount() async {
    try {
      final dbHelper = DatabaseHelper();
      final localDataSource = LocalDataSource(dbHelper);
      final pendingAudits = await localDataSource.getUnsyncedAuditSubmissions();
      return pendingAudits.length;
    } catch (e) {
      debugPrint('Error getting pending audit count: $e');
      return 0;
    }
  }

  Future<bool> _checkIfAdmin() async {
    // Check stored admin role first (for demo admin)
    final prefs = await SharedPreferences.getInstance();
    final storedRole = prefs.getString('userRole');
    if (storedRole == 'admin') {
      return true;
    }

    try {
      final currentUser = Supabase.instance.client.auth.currentUser;
      if (currentUser != null) {
        final userResponse = await Supabase.instance.client
            .from('users')
            .select('role, email')
            .eq('id', currentUser.id)
            .single();

        return userResponse['role'] == 'admin' ||
            userResponse['email'] == 'admin@auditapp.com';
      }
      return false;
    } catch (e) {
      debugPrint('Error checking admin status: $e');
      return false;
    }
  }

  Future<void> _captureLocation() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Location permissions are permanently denied.'),
          ),
        );
      }
      return;
    }

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Getting current location...')),
      );
    }

    try {
      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Location captured: ${position.latitude.toStringAsFixed(4)}, ${position.longitude.toStringAsFixed(4)}',
            ),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Error getting location: $e')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return PopScope(
      canPop: false, // Disable back button
      child: Scaffold(
        body: IndexedStack(
          index: _currentIndex,
          children: [
            _buildDashboard(l10n),
            _buildAuditsList(l10n),
            _buildProfile(l10n),
            _buildSettings(l10n),
          ],
        ),
        bottomNavigationBar: _buildBottomNav(l10n),
        floatingActionButton: _currentIndex == 0
            ? Container(
                height: 56,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [AppColors.secondaryColor, AppColors.primaryLight],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(28),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.secondaryColor.withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(28),
                    onTap: () => _showSchemeSelector(l10n),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 0,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.add_circle_outline,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            l10n?.startAudit ?? 'Start New Audit',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              )
            : null,
      ),
    );
  }

  Widget _buildDashboard(AppLocalizations? l10n) {
    final user = Supabase.instance.client.auth.currentUser;
    final meta = user?.userMetadata ?? {};
    final userIdentifier =
        meta['name'] ??
        meta['full_name'] ??
        user?.email ??
        user?.phone ??
        'Auditor';
    final String? avatarUrl = meta['avatar_url'];

    return CustomScrollView(
      slivers: [
        // App Bar
        SliverAppBar(
          expandedHeight: 180,
          floating: false,
          pinned: true,
          backgroundColor: AppColors.primaryColor,
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [AppColors.primaryColor, AppColors.primaryDark],
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: Colors.white.withValues(
                              alpha: 0.2,
                            ),
                            backgroundImage:
                                avatarUrl != null && avatarUrl.isNotEmpty
                                ? NetworkImage(avatarUrl)
                                : null,
                            child: avatarUrl == null || avatarUrl.isEmpty
                                ? const Icon(
                                    Icons.person,
                                    size: 35,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n?.welcomeBack ?? 'Welcome back',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.8),
                                    fontSize: 14,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  userIdentifier,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Admin button
                          IconButton(
                            onPressed: () {
                              Navigator.pushReplacementNamed(context, '/admin-panel');
                            },
                            icon: const Icon(
                              Icons.admin_panel_settings,
                              color: Colors.white,
                            ),
                            tooltip: 'Admin Panel',
                          ),
                          IconButton(
                            onPressed: () =>
                                Navigator.pushNamed(context, '/notifications'),
                            icon: const Icon(
                              Icons.notifications_outlined,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),

        // Stats Cards
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Stats Row
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        title: l10n?.totalAudits ?? 'Total',
                        value: '${_recentAudits.length}',
                        icon: Icons.assignment,
                        color: AppColors.primaryColor,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: l10n?.completedAudits ?? 'Completed',
                        value:
                            '${_recentAudits.where((a) => a.status == "approved" || a.status == "synced").length}',
                        icon: Icons.check_circle,
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        title: l10n?.draftAudits ?? 'Drafts',
                        value:
                            '${_recentAudits.where((a) => a.status == "draft").length}',
                        icon: Icons.edit_note,
                        color: AppColors.warning,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Pending uploads warning
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.warning.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppColors.warning.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.warning.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.cloud_upload_outlined,
                          color: AppColors.warning,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n?.pendingUploads ?? 'Pending Uploads',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.warning,
                              ),
                            ),
                            Text(
                              '$_pendingAuditCount items waiting to sync',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: _syncPendingAudits,
                        child: const Text('Sync Now'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Quick Actions
                Text(
                  'Quick Actions',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.camera_alt,
                        label: l10n?.takePhoto ?? 'Take Photo',
                        color: AppColors.secondaryColor,
                        onTap: () {
                          showCamera(context);
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.location_on,
                        label: l10n?.captureLocation ?? 'Location',
                        color: AppColors.accentBlue,
                        onTap: () {
                          _captureLocation();
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _QuickActionCard(
                        icon: Icons.qr_code_scanner,
                        label: 'Scan QR',
                        color: AppColors.accentGreen,
                        onTap: () async {
                          final result = await Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => const QRScannerScreen(),
                            ),
                          );
                          if (result != null && mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('QR Code: $result'),
                                backgroundColor: AppColors.success,
                                duration: const Duration(seconds: 4),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Available Schemes
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      l10n?.selectScheme ?? 'Select Scheme',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    TextButton(
                      onPressed: () => _showSchemeSelector(l10n),
                      child: Text(l10n?.viewAll ?? 'View All'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),

        // Scheme Cards
        SliverList(
          delegate: SliverChildBuilderDelegate((context, index) {
            final scheme = _availableSchemes[index];
            return _SchemeCard(
              scheme: scheme,
              onTap: () => _startNewAudit(scheme),
            );
          }, childCount: _availableSchemes.length),
        ),

        const SliverToBoxAdapter(child: SizedBox(height: 100)),
      ],
    );
  }

  Widget _buildAuditsList(AppLocalizations? l10n) {
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.myAudits ?? 'My Audits'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: _recentAudits.isEmpty
          ? EmptyState(
              icon: Icons.assignment_outlined,
              title: l10n?.noAudits ?? 'No audits yet',
              subtitle: 'Start your first audit from the home screen',
              actionText: l10n?.startAudit ?? 'Start Audit',
              onAction: () {},
            )
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _recentAudits.length,
              itemBuilder: (context, index) {
                final audit = _recentAudits[index];
                return _AuditListItem(audit: audit);
              },
            ),
    );
  }

  Widget _buildProfile(AppLocalizations? l10n) {
    final user = Supabase.instance.client.auth.currentUser;
    final profileMeta = user?.userMetadata ?? {};
    final userIdentifier =
        profileMeta['name'] ??
        profileMeta['full_name'] ??
        user?.email ??
        user?.phone ??
        'Auditor Participant';
    final String? profileAvatarUrl = profileMeta['avatar_url'];

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.navProfile ?? 'Account'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Profile Header
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Stack(
                    children: [
                      Container(
                        width: 100,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.primaryLight.withValues(alpha: 0.2),
                          shape: BoxShape.circle,
                          image:
                              profileAvatarUrl != null &&
                                  profileAvatarUrl.isNotEmpty
                              ? DecorationImage(
                                  image: NetworkImage(profileAvatarUrl),
                                  fit: BoxFit.cover,
                                )
                              : null,
                        ),
                        child:
                            profileAvatarUrl == null || profileAvatarUrl.isEmpty
                            ? const Icon(
                                Icons.person,
                                size: 60,
                                color: AppColors.primaryColor,
                              )
                            : null,
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: AppColors.secondaryColor,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 20,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    userIdentifier,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Auditor',
                    style: TextStyle(
                      fontSize: 16,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  CustomButton(
                    text: l10n?.editProfile ?? 'Edit Profile',
                    isOutlined: true,
                    onPressed: () {
                      Navigator.pushNamed(context, '/edit-profile');
                    },
                    width: 150,
                    height: 44,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Profile Info
            CustomCard(
              child: Column(
                children: [
                  _ProfileInfoRow(
                    icon: Icons.phone,
                    label: l10n?.phoneNumber ?? 'Phone',
                    value: user?.phone ?? 'Not provided',
                  ),
                  const Divider(),
                  _ProfileInfoRow(
                    icon: Icons.email,
                    label: l10n?.email ?? 'Email',
                    value: user?.email ?? 'Not provided',
                  ),
                  const Divider(),
                  _ProfileInfoRow(
                    icon: Icons.calendar_today,
                    label: l10n?.memberSince ?? 'Member Since',
                    value: user?.createdAt != null
                        ? user!.createdAt.split('T')[0]
                        : 'Unknown',
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Account Actions
            CustomCard(
              child: Column(
                children: [
                  _AccountActionTile(
                    icon: Icons.history,
                    title: l10n?.myUploads ?? 'My Uploads',
                    onTap: () {},
                  ),
                  const Divider(),
                  _AccountActionTile(
                    icon: Icons.logout,
                    title: l10n?.logout ?? 'Logout',
                    color: AppColors.error,
                    onTap: () {
                      Navigator.pushReplacementNamed(context, '/login');
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSettings(AppLocalizations? l10n) {
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n?.navSettings ?? 'Settings'),
        backgroundColor: AppColors.primaryColor,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Language Section
            Text(
              l10n?.language ?? 'Language',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            CustomCard(
              onTap: () => _showLanguageSelector(l10n),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.primaryColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.language,
                      color: AppColors.primaryColor,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n?.selectLanguage ?? 'Select Language',
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        const Text(
                          'English',
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // App Settings
            Text(
              'App Settings',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            CustomCard(
              child: Column(
                children: [
                  _SettingsToggle(
                    icon: _notificationsEnabled
                        ? Icons.notifications_active
                        : Icons.notifications_off_outlined,
                    title: l10n?.notifications ?? 'Notifications',
                    value: _notificationsEnabled,
                    onChanged: _toggleNotifications,
                  ),
                  const Divider(),
                  _SettingsToggle(
                    icon: _isOffline
                        ? Icons.cloud_off
                        : Icons.cloud_done_outlined,
                    title: l10n?.offlineMode ?? 'Offline Mode',
                    subtitle: _isOffline && !_manualOfflineOverride
                        ? 'Auto-activated (no internet)'
                        : null,
                    value: _isOffline,
                    onChanged: _toggleOfflineMode,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // About Section
            Text(
              l10n?.about ?? 'About',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            CustomCard(
              child: Column(
                children: [
                  _AccountActionTile(
                    icon: Icons.info_outline,
                    title: l10n?.version ?? 'Version',
                    trailing: const Text('1.0.0'),
                  ),
                  const Divider(),
                  _AccountActionTile(
                    icon: Icons.privacy_tip_outlined,
                    title: l10n?.privacyPolicy ?? 'Privacy Policy',
                    onTap: () {},
                  ),
                  const Divider(),
                  _AccountActionTile(
                    icon: Icons.description_outlined,
                    title: l10n?.termsOfService ?? 'Terms of Service',
                    onTap: () {},
                  ),
                  const Divider(),
                  _AccountActionTile(
                    icon: Icons.help_outline,
                    title: l10n?.contactSupport ?? 'Contact Support',
                    onTap: () {},
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Clear Cache
            CustomCard(
              onTap: () {},
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.delete_outline,
                      color: AppColors.error,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      l10n?.clearCache ?? 'Clear Cache',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildBottomNav(AppLocalizations? l10n) {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: (index) {
        if (index == 2) {
          // Navigate to edit profile screen when profile icon is tapped
          Navigator.pushNamed(context, '/edit-profile');
        } else {
          setState(() => _currentIndex = index);
        }
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppColors.primaryColor,
      unselectedItemColor: AppColors.textHint,
      items: [
        BottomNavigationBarItem(
          icon: const Icon(Icons.home_outlined),
          activeIcon: const Icon(Icons.home),
          label: l10n?.navHome ?? 'Home',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.assignment_outlined),
          activeIcon: const Icon(Icons.assignment),
          label: l10n?.navAudits ?? 'Audits',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.account_circle_outlined),
          activeIcon: const Icon(Icons.account_circle),
          label: l10n?.navProfile ?? 'Account',
        ),
        BottomNavigationBarItem(
          icon: const Icon(Icons.settings_outlined),
          activeIcon: const Icon(Icons.settings),
          label: l10n?.navSettings ?? 'Settings',
        ),
      ],
    );
  }

  void _showSchemeSelector(AppLocalizations? l10n) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.7,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.dividerColor,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                l10n?.selectScheme ?? 'Select Scheme',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: _availableSchemes.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32.0),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: AppColors.warning.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.assignment_late_outlined,
                                size: 48,
                                color: AppColors.warning,
                              ),
                            ),
                            const SizedBox(height: 24),
                            Text(
                              l10n?.noAudits ?? 'No Schemes Found',
                              style: Theme.of(context).textTheme.titleLarge
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'It looks like your database is empty. You can proceed with a default offline template instead.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: AppColors.textSecondary,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 32),
                            Container(
                              width: double.infinity,
                              height: 56,
                              decoration: BoxDecoration(
                                gradient: const LinearGradient(
                                  colors: [
                                    AppColors.primaryColor,
                                    AppColors.primaryLight,
                                  ],
                                ),
                                borderRadius: BorderRadius.circular(16),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppColors.primaryColor.withValues(
                                      alpha: 0.3,
                                    ),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Material(
                                color: Colors.transparent,
                                child: InkWell(
                                  borderRadius: BorderRadius.circular(16),
                                  onTap: () {
                                    Navigator.pop(context);
                                    _startNewAudit(
                                      AuditScheme(
                                        id: const Uuid()
                                            .v4(), // Fixes UUID casting issues in Supabase
                                        name: 'Standard Audit Form',
                                        description: 'Default Offline Template',
                                        sections: [],
                                        createdAt: DateTime.now(),
                                      ),
                                    );
                                  },
                                  child: const Center(
                                    child: Text(
                                      'Use Default Template',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 16,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      itemCount: _availableSchemes.length,
                      itemBuilder: (context, index) {
                        final scheme = _availableSchemes[index];
                        return _SchemeListItem(
                          scheme: scheme,
                          onTap: () {
                            Navigator.pop(context);
                            _startNewAudit(scheme);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  void _showLanguageSelector(AppLocalizations? l10n) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              l10n?.selectLanguage ?? 'Select Language',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 20),
            _LanguageOption(
              flag: '🇬🇧',
              name: 'English',
              isSelected: true,
              onTap: () => Navigator.pop(context),
            ),
            _LanguageOption(
              flag: '🇪🇸',
              name: 'Español',
              isSelected: false,
              onTap: () => Navigator.pop(context),
            ),
            _LanguageOption(
              flag: '🇫🇷',
              name: 'Français',
              isSelected: false,
              onTap: () => Navigator.pop(context),
            ),
            _LanguageOption(
              flag: '🇩🇪',
              name: 'Deutsch',
              isSelected: false,
              onTap: () => Navigator.pop(context),
            ),
            _LanguageOption(
              flag: '🇮🇹',
              name: 'Italiano',
              isSelected: false,
              onTap: () => Navigator.pop(context),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  void _startNewAudit(AuditScheme scheme) {
    Navigator.of(context).pushNamed('/new-audit', arguments: scheme).then((
      result,
    ) {
      _loadData();
    });
  }
}

// Helper Widgets
class _StatCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _StatCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _QuickActionCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: color.withValues(alpha: 0.2)),
        ),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _SchemeCard extends StatelessWidget {
  final AuditScheme scheme;
  final VoidCallback onTap;

  const _SchemeCard({required this.scheme, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: AppColors.primaryColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assignment,
                  color: AppColors.primaryColor,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      scheme.name,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      scheme.description,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios,
                size: 16,
                color: AppColors.textHint,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SchemeListItem extends StatelessWidget {
  final AuditScheme scheme;
  final VoidCallback onTap;

  const _SchemeListItem({required this.scheme, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.all(16),
        leading: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: AppColors.primaryColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.assignment, color: AppColors.primaryColor),
        ),
        title: Text(
          scheme.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Text(scheme.description),
        trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      ),
    );
  }
}

class _AuditListItem extends StatelessWidget {
  final AuditSubmission audit;

  const _AuditListItem({required this.audit});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    audit.schemeName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
                StatusBadge(status: audit.status),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Icon(
                  Icons.location_on_outlined,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  audit.locationName ?? 'Unknown location',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(
                  Icons.access_time,
                  size: 16,
                  color: AppColors.textSecondary,
                ),
                const SizedBox(width: 4),
                Text(
                  _formatDate(audit.createdAt),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);

    if (diff.inDays > 0) {
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes} minute${diff.inMinutes > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
}

class _ProfileInfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _ProfileInfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: AppColors.textSecondary, size: 20),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
              ),
              Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
            ],
          ),
        ],
      ),
    );
  }
}

class _AccountActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback? onTap;
  final Color? color;
  final Widget? trailing;

  const _AccountActionTile({
    required this.icon,
    required this.title,
    this.onTap,
    this.color,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color ?? AppColors.textPrimary),
      title: Text(
        title,
        style: TextStyle(color: color, fontWeight: FontWeight.w500),
      ),
      trailing: trailing ?? const Icon(Icons.chevron_right, size: 20),
    );
  }
}

class _SettingsToggle extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final void Function(bool) onChanged;

  const _SettingsToggle({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (value ? AppColors.primaryColor : AppColors.textSecondary)
                  .withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: value ? AppColors.primaryColor : AppColors.textSecondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                if (subtitle != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      subtitle!,
                      style: TextStyle(
                        fontSize: 11,
                        color: AppColors.warning,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.primaryColor,
            activeTrackColor: AppColors.primaryColor.withValues(alpha: 0.3),
          ),
        ],
      ),
    );
  }
}

class _LanguageOption extends StatelessWidget {
  final String flag;
  final String name;
  final bool isSelected;
  final VoidCallback onTap;

  const _LanguageOption({
    required this.flag,
    required this.name,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      contentPadding: EdgeInsets.zero,
      leading: Text(flag, style: const TextStyle(fontSize: 24)),
      title: Text(name),
      trailing: isSelected
          ? const Icon(Icons.check_circle, color: AppColors.primaryColor)
          : null,
    );
  }
}
