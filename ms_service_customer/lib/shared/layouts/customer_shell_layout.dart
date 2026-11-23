import 'package:flutter/material.dart';
import '../../app/theme/app_colors.dart';
import '../../features/home/screens/customer_home_screen.dart';
import '../../features/booking/screens/book_service_screen.dart';
import '../../features/orders/screens/my_orders_screen.dart';
import '../../features/billing/screens/bills_screen.dart';
import '../../features/profile/screens/customer_profile_screen.dart';

class CustomerShellLayout extends StatefulWidget {
  final int initialIndex;

  const CustomerShellLayout({super.key, this.initialIndex = 0});

  @override
  State<CustomerShellLayout> createState() => _CustomerShellLayoutState();
}

class _CustomerShellLayoutState extends State<CustomerShellLayout> {
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
  }

  void _onTabTapped(int index) {
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      CustomerHomeScreen(onTabSwitch: _onTabTapped),
      BookServiceScreen(onTabSwitch: _onTabTapped),
      MyOrdersScreen(onTabSwitch: _onTabTapped),
      const BillsScreen(),
      const CustomerProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(
        index: _currentIndex,
        children: screens,
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppColors.primary,
        unselectedItemColor: AppColors.textMuted,
        selectedFontSize: 11,
        unselectedFontSize: 11,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.home_outlined),
            activeIcon: Icon(Icons.home),
            label: 'Home',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.add_circle_outline),
            activeIcon: Icon(Icons.add_circle),
            label: 'Book',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.assignment_outlined),
            activeIcon: Icon(Icons.assignment),
            label: 'My Orders',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.receipt_long_outlined),
            activeIcon: Icon(Icons.receipt_long),
            label: 'Bills',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Account',
          ),
        ],
      ),
    );
  }
}
