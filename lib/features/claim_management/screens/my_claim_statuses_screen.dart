import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/claim.dart';
import '../widgets/claim_scaffold.dart';
import '../widgets/status_badge.dart';

class MyClaimStatusesScreen extends StatefulWidget {
  const MyClaimStatusesScreen({super.key, required this.userId});

  final String userId;

  @override
  State<MyClaimStatusesScreen> createState() => _MyClaimStatusesScreenState();
}

class _MyClaimStatusesScreenState extends State<MyClaimStatusesScreen> {
  late final _claims = FirebaseFirestore.instance
      .collection('claims')
      .where('userId', isEqualTo: widget.userId)
      .snapshots();

  @override
  Widget build(BuildContext context) {
    return ClaimScaffold(
      title: 'My claim statuses',
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _claims,
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(child: Text('Unable to load your claims.'));
          }
          final claims = snapshot.data?.docs;
          if (claims == null) {
            return const Center(child: CircularProgressIndicator());
          }
          if (claims.isEmpty) {
            return const Center(child: Text('No submitted claims yet.'));
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: claims.length,
            itemBuilder: (context, index) {
              final claim = claims[index];
              final data = claim.data();
              final status = ClaimStatus.values
                  .where((status) => status.value == data['status'])
                  .firstOrNull;
              return Card(
                child: ListTile(
                  title: Text('${data['claimType'] ?? 'Insurance'} claim'),
                  subtitle: Text('${data['claimId'] ?? claim.id}'),
                  trailing: status == null
                      ? const Text('Status unavailable')
                      : StatusBadge(status: status),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
