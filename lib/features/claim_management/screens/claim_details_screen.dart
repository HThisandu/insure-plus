import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../../services/storage_service.dart';
import '../models/claim_document.dart';
import '../services/firestore_claim_service.dart';

import '../widgets/claim_scaffold.dart';

import '../services/claim_service.dart';
import '../widgets/status_badge.dart';
import 'claim_review_screen.dart';

class ClaimDetailsScreen extends StatelessWidget {
  const ClaimDetailsScreen({
    super.key,
    required this.service,
    required this.claimId,
  });

  final ClaimService service;
  final String claimId;

  Future<void> _downloadDocument(
    BuildContext context,
    ClaimDocument document,
  ) async {
    try {
      final bytes = await StorageService().downloadClaimDocument(
        storagePath: document.storagePath,
      );
      if (!context.mounted) return;
      await FilePicker.saveFile(fileName: document.fileName, bytes: bytes);
    } catch (_) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to download this document.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dates = MaterialLocalizations.of(context);
    return ClaimScaffold(
      title: 'Claim details',
      body: SafeArea(
        child: ListenableBuilder(
          listenable: service,
          builder: (context, _) {
            final claim = service.findClaim(claimId);
            if (claim == null) {
              return const Center(child: Text('Claim unavailable.'));
            }
            return ListView(
              padding: const EdgeInsets.all(24),
              children: [
                Text(
                  claim.claimId,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(status: claim.status),
                ),
                ListTile(
                  title: const Text('Type'),
                  subtitle: Text(claim.claimType),
                ),
                ListTile(
                  title: const Text('Policy'),
                  subtitle: Text(claim.policyId),
                ),
                ListTile(
                  title: const Text('Policyholder ID'),
                  subtitle: Text(claim.userId),
                ),
                ListTile(
                  title: const Text('Claim amount'),
                  subtitle: Text('LKR ${claim.claimAmount.toStringAsFixed(2)}'),
                ),
                ListTile(
                  title: const Text('Submitted on'),
                  subtitle: Text(
                    dates.formatMediumDate(claim.createdAt.toLocal()),
                  ),
                ),
                ListTile(
                  title: const Text('Description'),
                  subtitle: Text(claim.description),
                ),
                const Divider(),
                Text(
                  'Documents',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (claim.documents.isEmpty)
                  const Text('No documents attached.'),
                for (final document in claim.documents)
                  ListTile(
                    leading: const Icon(Icons.description_outlined),
                    title: Text(document.fileName),
                    trailing:
                        service is FirestoreClaimService &&
                            document.storagePath.isNotEmpty
                        ? IconButton(
                            tooltip: 'Download document',
                            onPressed: () =>
                                _downloadDocument(context, document),
                            icon: const Icon(Icons.download_outlined),
                          )
                        : null,
                    subtitle: Text(
                      '${document.documentType} · ${dates.formatMediumDate(document.uploadedAt.toLocal())}',
                    ),
                  ),
                if (service.reviewOptions(claim.status).isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () async {
                      final status = await Navigator.of(context).push<String>(
                        MaterialPageRoute(
                          builder: (_) =>
                              ClaimReviewScreen(service: service, claim: claim),
                        ),
                      );
                      if (context.mounted && status != null) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Claim status updated to ${status.toLowerCase()}.',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Review claim'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}
