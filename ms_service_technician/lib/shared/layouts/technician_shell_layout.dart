import 'package:flutter/material.dart';
import '../../features/attendance/screens/attendance_screen.dart';
import '../../features/dashboard/screens/technician_dashboard_screen.dart';
import '../../features/earnings/screens/earnings_screen.dart';
import '../../features/jobs/screens/job_list_screen.dart';
import '../../features/profile/screens/technician_profile_screen.dart';

class TechnicianShellLayout extends StatefulWidget {
  final int initialIndex;

  const TechnicianShellLayout({super.key, this.initialIndex = 0});

  @override
  State<TechnicianShellLayout> createState() => _TechnicianShellLayoutState();
}

class _TechnicianShellLayoutState extends State<TechnicianShellLayout> {
  late int _currentIndex;

  final List<Widget> _pages = const [
    TechnicianDashboardScreen(),
    JobListScreen(),
    AttendanceScreen(),
    EarningsScreen(),
    TechnicianProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.handyman_outlined),
            activeIcon: Icon(Icons.handyman),
            label: 'My Jobs',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.schedule_outlined),
            activeIcon: Icon(Icons.schedule),
            label: 'Attendance',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.payments_outlined),
            activeIcon: Icon(Icons.payments),
            label: 'Earnings',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
