import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../services/storage_service.dart';
import '../models/claim_document.dart';
import '../services/claim_service.dart';
import '../widgets/claim_scaffold.dart';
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

  Future<void> _previewDocument(
    BuildContext context,
    ClaimDocument document,
  ) async {
    if (document.storagePath.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No storage path recorded for file.')),
      );
      return;
    }

    try {
      final Uint8List bytes = await StorageService().downloadClaimDocument(
        storagePath: document.storagePath,
      );
      if (!context.mounted) return;

      final isPdf = document.fileName.toLowerCase().endsWith('.pdf');
      showDialog<void>(
        context: context,
        builder: (dialogContext) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520, maxHeight: 560),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AppBar(
                  automaticallyImplyLeading: false,
                  title: Text(
                    document.fileName,
                    overflow: TextOverflow.ellipsis,
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.of(dialogContext).pop(),
                    ),
                  ],
                ),
                Flexible(
                  child: isPdf
                      ? Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            'Downloaded PDF (${(bytes.length / 1024).toStringAsFixed(1)} KB) from claim-documents bucket.',
                          ),
                        )
                      : InteractiveViewer(
                          child: Image.memory(
                            bytes,
                            fit: BoxFit.contain,
                            errorBuilder: (_, _, _) => const Padding(
                              padding: EdgeInsets.all(24),
                              child: Text('Unable to display document preview.'),
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
      );
    } catch (error) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Unable to download document: $error')),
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
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          claim.claimId,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        StatusBadge(status: claim.status),
                        const Divider(height: 24),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Claim Type'),
                          subtitle: Text(claim.claimType),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Policy ID'),
                          subtitle: Text(claim.policyId),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Policyholder ID'),
                          subtitle: Text(claim.userId),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Claim Amount'),
                          subtitle: Text(
                            'LKR ${claim.claimAmount.toStringAsFixed(2)}',
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Submitted On'),
                          subtitle: Text(
                            dates.formatMediumDate(claim.createdAt.toLocal()),
                          ),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Details & Description'),
                          subtitle: Text(claim.description),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Uploaded Documents (${claim.documents.length})',
                          style: Theme.of(context).textTheme.titleMedium
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 8),
                        if (claim.documents.isEmpty)
                          const Text('No documents attached.'),
                        for (final document in claim.documents)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: const Icon(Icons.description_outlined),
                            title: Text(document.fileName),
                            subtitle: Text(
                              '${document.documentType} · ${dates.formatMediumDate(document.uploadedAt.toLocal())}',
                            ),
                            trailing: IconButton(
                              tooltip: 'View document',
                              icon: const Icon(Icons.visibility_outlined),
                              onPressed: () =>
                                  _previewDocument(context, document),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (service.reviewOptions(claim.status).isNotEmpty) ...[
                  const SizedBox(height: 20),
                  FilledButton.icon(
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
                    icon: const Icon(Icons.fact_check_outlined),
                    label: const Text('Review / Approve or Reject Claim'),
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
