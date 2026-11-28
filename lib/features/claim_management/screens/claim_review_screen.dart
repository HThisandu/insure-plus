import 'package:flutter/material.dart';

import '../models/claim.dart';
import '../services/claim_service.dart';
import '../widgets/claim_scaffold.dart';
import '../widgets/status_badge.dart';

class ClaimReviewScreen extends StatefulWidget {
  const ClaimReviewScreen({
    super.key,
    required this.service,
    required this.claim,
  });

  final ClaimService service;
  final Claim claim;

  @override
  State<ClaimReviewScreen> createState() => _ClaimReviewScreenState();
}

class _ClaimReviewScreenState extends State<ClaimReviewScreen> {
  ClaimStatus? _nextStatus;
  bool _stale = false;
  bool _saving = false;
  String? _errorText;

  Future<void> _save() async {
    final nextStatus = _nextStatus;
    if (nextStatus == null || _saving) return;
    setState(() {
      _saving = true;
      _errorText = null;
    });
    try {
      final saved = await widget.service.updateStatus(
        widget.claim.claimId,
        widget.claim.status,
        nextStatus,
      );
      if (!mounted) return;
      if (saved && ModalRoute.of(context)?.isCurrent == true) {
        Navigator.of(context).pop(nextStatus.label);
      } else {
        setState(() => _stale = true);
      }
    } catch (error) {
      if (mounted) {
        final raw = error.toString();
        final isPermission =
            raw.contains('permission-denied') ||
            raw.contains('42501') ||
            raw.contains('administrator');
        setState(() {
          _errorText = isPermission
              ? 'Permission denied: Your signed-in account needs Admin / OperationsStaff role permissions in Firebase / Supabase rules to change claim decisions.'
              : 'Unable to save status: $error';
        });
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final options = widget.service.reviewOptions(widget.claim.status);

    return ClaimScaffold(
      title: 'Review claim',
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(24),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.claim.claimId,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${widget.claim.claimType} · Policy ${widget.claim.policyId} · LKR ${widget.claim.claimAmount.toStringAsFixed(2)}',
                    ),
                    const SizedBox(height: 10),
                    StatusBadge(status: widget.claim.status),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Select Review Decision',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 10),
            for (final status in options)
              Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: ListTile(
                  enabled: !_stale && !_saving,
                  onTap: () => setState(() => _nextStatus = status),
                  leading: Icon(
                    _nextStatus == status
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: ClaimScaffold.navy,
                  ),
                  title: Text(
                    status.label,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  subtitle: Text(_decisionDescription(status)),
                ),
              ),
            if (_errorText != null) ...[
              const SizedBox(height: 12),
              Card(
                color: const Color(0xFFFEE2E2),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    _errorText!,
                    style: const TextStyle(color: Color(0xFFB91C1C)),
                  ),
                ),
              ),
            ],
            if (_stale)
              const Padding(
                padding: EdgeInsets.only(top: 12),
                child: Text(
                  'This claim changed. Go back to see its current status.',
                ),
              ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _nextStatus == null || _stale || _saving
                  ? null
                  : _save,
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle_outline),
              label: Text(
                _saving
                    ? 'Saving decision…'
                    : (_nextStatus != null
                          ? 'Confirm: ${_nextStatus!.label}'
                          : 'Select a decision'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _decisionDescription(ClaimStatus status) => switch (status) {
    ClaimStatus.underReview =>
      'Mark claim as currently being verified by operations.',
    ClaimStatus.moreInfoRequired =>
      'Request additional bills, receipts, or accident photos from policyholder.',
    ClaimStatus.approved =>
      'Approve claim for payout settlement under policy coverage.',
    ClaimStatus.rejected => 'Reject claim under policy terms and exclusions.',
    ClaimStatus.submitted => 'Initial submitted state.',
  };
}
