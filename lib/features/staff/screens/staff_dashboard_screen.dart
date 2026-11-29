import 'package:flutter/material.dart';

import '../../claim_management/screens/firestore_claims_screen.dart';

import 'package:cloud_firestore/cloud_firestore.dart';

import 'user_management_screen.dart';
import 'reports_screen.dart';

class StaffDashboardScreen extends StatelessWidget {
  const StaffDashboardScreen({super.key, required this.role});

  final String role;

  bool get isAdmin => role == 'Admin';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Insure-Plus Staff'),
        actions: [IconButton(icon: const Icon(Icons.logout), onPressed: () {})],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'Welcome, $role',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 20),

          _dashboardItem(
            context,
            icon: Icons.assignment_outlined,
            title: 'Claim Management',
            subtitle: 'Review and manage all claims',
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => FirestoreClaimsScreen(
                    firestore: FirebaseFirestore.instance,
                  ),
                ),
              );
            },
          ),

          if (isAdmin) ...[
            _dashboardItem(
              context,
              icon: Icons.people_outline,
              title: 'User Management',
              subtitle: 'Manage users and staff roles',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const UserManagementScreen(),
                  ),
                );
              },
            ),
            _dashboardItem(
              context,
              icon: Icons.bar_chart_outlined,
              title: 'Reports',
              subtitle: 'View system reports',
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ReportsScreen()),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  Widget _dashboardItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Card(
      child: ListTile(
        leading: Icon(icon, size: 30),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
