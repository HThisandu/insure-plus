
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState
    extends State<UserManagementScreen> {
  final TextEditingController _searchController =
      TextEditingController();

  String _selectedRole = 'All';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showUserDetails(
    BuildContext context,
    Map<String, dynamic> data,
  ) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(data['fullName'] ?? 'User Details'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${data['email'] ?? 'N/A'}'),
            const SizedBox(height: 10),
            Text('Phone: ${data['phoneNumber'] ?? 'N/A'}'),
            const SizedBox(height: 10),
            Text('Role: ${data['role'] ?? 'Unknown'}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('users')
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (snapshot.hasError) {
            return const Center(
              child: Text('Unable to load users.'),
            );
          }

          final allUsers = snapshot.data?.docs ?? [];

          final search = _searchController.text.toLowerCase();

          final filteredUsers = allUsers.where((document) {
            final data = document.data();

            final name =
                (data['fullName'] ?? '').toString().toLowerCase();
            final email =
                (data['email'] ?? '').toString().toLowerCase();
            final phone =
                (data['phoneNumber'] ?? '').toString().toLowerCase();
            final role = (data['role'] ?? 'Unknown').toString();

            final matchesSearch =
                name.contains(search) ||
                email.contains(search) ||
                phone.contains(search);

            final matchesRole =
                _selectedRole == 'All' || role == _selectedRole;

            return matchesSearch && matchesRole;
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    TextField(
                      controller: _searchController,
                      decoration: InputDecoration(
                        hintText: 'Search by name, email or phone',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                          icon: const Icon(Icons.clear),
                          onPressed: () {
                            _searchController.clear();
                            setState(() {});
                          },
                        ),
                        border: const OutlineInputBorder(),
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      initialValue: _selectedRole,
                      decoration: const InputDecoration(
                        labelText: 'Filter by role',
                        border: OutlineInputBorder(),
                      ),
                      items: const [
                        DropdownMenuItem(
                          value: 'All',
                          child: Text('All Roles'),
                        ),
                        DropdownMenuItem(
                          value: 'Policyholder',
                          child: Text('Policyholder'),
                        ),
                        DropdownMenuItem(
                          value: 'OperationsStaff',
                          child: Text('Operations Staff'),
                        ),
                        DropdownMenuItem(
                          value: 'Admin',
                          child: Text('Admin'),
                        ),
                      ],
                      onChanged: (value) {
                        setState(() {
                          _selectedRole = value ?? 'All';
                        });
                      },
                    ),
                  ],
                ),
              ),

              Card(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                child: ListTile(
                  leading: const Icon(Icons.people_outline),
                  title: const Text('Total Registered Users'),
                  trailing: Text(
                    '${allUsers.length}',
                    style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Showing ${filteredUsers.length} users',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),

              Expanded(
                child: filteredUsers.isEmpty
                    ? const Center(
                        child: Text('No matching users found.'),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                        ),
                        itemCount: filteredUsers.length,
                        itemBuilder: (context, index) {
                          final document = filteredUsers[index];
                          final data = document.data();

                          final name =
                              (data['fullName'] ?? 'Unknown User')
                                  .toString();
                          final email =
                              (data['email'] ?? 'No email').toString();
                          final role =
                              (data['role'] ?? 'Unknown').toString();

                          return Card(
                            margin: const EdgeInsets.only(bottom: 10),
                            child: ListTile(
                              leading: CircleAvatar(
                                child: Text(
                                  name.isNotEmpty
                                      ? name[0].toUpperCase()
                                      : '?',
                                ),
                              ),
                              title: Text(name),
                              subtitle: Text('$email\n$role'),
                              isThreeLine: true,
                              trailing: const Icon(
                                Icons.info_outline,
                              ),
                              onTap: () {
                                _showUserDetails(context, data);
                              },
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}
