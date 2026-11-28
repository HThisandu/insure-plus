import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../services/firestore_claim_service.dart';
import 'claims_dashboard_screen.dart';

class FirestoreClaimsScreen extends StatefulWidget {
  const FirestoreClaimsScreen({super.key, required this.firestore});

  final FirebaseFirestore firestore;

  @override
  State<FirestoreClaimsScreen> createState() => _FirestoreClaimsScreenState();
}

class _FirestoreClaimsScreenState extends State<FirestoreClaimsScreen> {
  FirestoreClaimService? _service;
  late Future<FirestoreClaimService> _load = _loadClaims();

  Future<FirestoreClaimService> _loadClaims() async {
    _service?.dispose();
    final service = await FirestoreClaimService.load(widget.firestore);
    if (mounted) {
      _service = service;
    } else {
      service.dispose();
    }
    return service;
  }

  void _reload() {
    setState(() {
      _load = _loadClaims();
    });
  }

  @override
  void dispose() {
    _service?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<FirestoreClaimService>(
      future: _load,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            appBar: AppBar(title: const Text('Claim Management')),
            body: const Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            appBar: AppBar(title: const Text('Claim Management')),
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Unable to load claims: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: _reload,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        final service = snapshot.data;
        if (service != null) {
          return Stack(
            children: [
              ClaimsDashboardScreen(service: service),
              Positioned(
                top: 8,
                right: 12,
                child: SafeArea(
                  child: IconButton(
                    tooltip: 'Refresh claims',
                    icon: const Icon(Icons.refresh),
                    onPressed: _reload,
                  ),
                ),
              ),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }
}
