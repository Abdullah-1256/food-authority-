import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/services/admin_service.dart';
import '../../../data/models/audit_models.dart';
import '../../../data/models/user_model.dart' as app_user;
import 'dashboard_screen.dart';
import 'submissions_screen.dart';
import 'schemes_screen.dart';
import 'users_screen.dart';

class AdminPanelScreen extends StatefulWidget {
  const AdminPanelScreen({super.key});

  @override
  State<AdminPanelScreen> createState() => _AdminPanelScreenState();
}

class _AdminPanelScreenState extends State<AdminPanelScreen> {
  final AdminService _adminService = AdminService();
  int _currentIndex = 0;
  Map<String, int>? _dashboardStats;

  final List<Widget> _screens = [
    const DashboardScreen(),
    const SubmissionsScreen(),
    const SchemesScreen(),
    const UsersScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _loadDashboardStats();
  }

  Future<void> _loadDashboardStats() async {
    try {
      final stats = await _adminService.getDashboardStats();
      if (mounted) {
        setState(() {
          _dashboardStats = stats;
        });
      }
    } catch (e) {
      debugPrint('Error loading dashboard stats: $e');
    }
  }

  Widget _buildNavIcon(IconData icon, int index) {
    return Stack(
      children: [
        Icon(icon),
        if (_dashboardStats != null && 
            (_dashboardStats!['pending'] ?? 0) > 0 &&
            index == 0)
          Positioned(
            right: 0,
            top: 0,
            child: Container(
              padding: const EdgeInsets.all(2),
              decoration: BoxDecoration(
                color: Colors.red,
                borderRadius: BorderRadius.circular(10),
              ),
              constraints: const BoxConstraints(
                minWidth: 16,
                minHeight: 16,
              ),
              child: Text(
                '${_dashboardStats!['pending']}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildBottomNavigationBar() {
    return Container(
      decoration: BoxDecoration(
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
          // Refresh stats when returning to dashboard
          if (index == 0) {
            _loadDashboardStats();
          }
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primaryColor,
        unselectedItemColor: Colors.grey,
        backgroundColor: Colors.white,
        elevation: 0,
        items: [
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.dashboard_outlined, 0),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.assignment_outlined, 1),
            label: 'Submissions',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.list_alt_outlined, 2),
            label: 'Schemes',
          ),
          BottomNavigationBarItem(
            icon: _buildNavIcon(Icons.people_outline, 3),
            label: 'Users',
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final isMobile = Responsive.isMobile(context);
          final isTablet = Responsive.isTablet(context);
          
          if (Responsive.isDesktop(context)) {
            // Desktop: Side navigation with content
            return Row(
              children: [
                // Side Navigation
                Container(
                  width: AppConstants.sideNavWidth,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.1),
                        blurRadius: 10,
                        offset: const Offset(2, 0),
                      ),
                    ],
                  ),
                  child: NavigationRail(
                    selectedIndex: _currentIndex,
                    onDestinationSelected: (index) {
                      setState(() {
                        _currentIndex = index;
                      });
                      if (index == 0) {
                        _loadDashboardStats();
                      }
                    },
                    labelType: NavigationRailLabelType.all,
                    destinations: [
                      NavigationRailDestination(
                        icon: _buildNavIcon(Icons.dashboard_outlined, 0),
                        label: Text('Dashboard'),
                      ),
                      NavigationRailDestination(
                        icon: _buildNavIcon(Icons.assignment_outlined, 1),
                        label: Text('Submissions'),
                      ),
                      NavigationRailDestination(
                        icon: _buildNavIcon(Icons.list_alt_outlined, 2),
                        label: Text('Schemes'),
                      ),
                      NavigationRailDestination(
                        icon: _buildNavIcon(Icons.people_outline, 3),
                        label: Text('Users'),
                      ),
                    ],
                  ),
                ),
                
                // Main Content
                Expanded(
                  child: Container(
                    constraints: const BoxConstraints(
                      maxWidth: AppConstants.maxContentWidth,
                    ),
                    child: _screens[_currentIndex],
                  ),
                ),
              ],
            );
          } else {
            // Mobile/Tablet: Bottom navigation
            return Scaffold(
              body: _screens[_currentIndex],
              bottomNavigationBar: _buildBottomNavigationBar(),
            );
          }
        },
      ),
    );
  }
}
