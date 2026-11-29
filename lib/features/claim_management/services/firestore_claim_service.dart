import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../../common/models/claim_status.dart' as common_status;
import '../../../modules/motor_claims/services/motor_claim_service.dart';
import '../../../modules/motor_claims/services/motor_claim_supabase_service.dart';
import '../models/claim.dart';
import '../models/claim_document.dart';
import 'claim_service.dart';

class FirestoreClaimService extends ClaimService {
  FirestoreClaimService._(
    this._collection,
    this._documentIds,
    this._motorClaimIds,
    super.claims,
  );

  final CollectionReference<Map<String, dynamic>> _collection;
  final Map<String, String> _documentIds;
  final Set<String> _motorClaimIds;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  static Future<FirestoreClaimService> load(FirebaseFirestore firestore) async {
    final collection = firestore.collection('claims');
    final claims = <Claim>[];
    final documentIds = <String, String>{};
    final motorClaimIds = <String>{};

    // 1. Load claims according to user role
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw StateError('User is not logged in.');
    }

    final token = await user.getIdTokenResult(true);
    final role = token.claims?['app_role'];

    final isStaff = role == 'Admin' || role == 'OperationsStaff';

    final QuerySnapshot<Map<String, dynamic>> snapshot;

    if (isStaff) {
      snapshot = await collection.get(const GetOptions(source: Source.server));
    } else {
      snapshot = await collection.where('userId', isEqualTo: user.uid).get();
    }

    for (final document in snapshot.docs) {
      final claim = _decodeFirestore(document.id, document.data());
      documentIds[claim.claimId] = document.id;
      claims.add(claim);
    }

    // 2. Load Motor Claims from Supabase PostgreSQL `public.claims`
    if (MotorClaimSupabaseService.instance.isSupabaseAvailable) {
      try {
        final motorClaims = await MotorClaimSupabaseService.instance
            .fetchClaimsFromSupabase();
        for (final mc in motorClaims) {
          if (documentIds.containsKey(mc.claimId)) continue;
          motorClaimIds.add(mc.claimId);
          claims.add(
            Claim(
              claimId: mc.claimId,
              userId: mc.userId,
              policyId: mc.policyId,
              claimType: 'Motor',
              claimAmount: mc.claimAmount,
              description:
                  'Vehicle: ${mc.vehicleDisplayName} | Incident: ${mc.incidentType} at ${mc.incidentLocation}\n${mc.description}',
              status: _fromValue(mc.status.value),
              createdAt: mc.createdAt,
              documents: [
                for (final doc in mc.documents)
                  ClaimDocument(
                    documentId: doc.documentId,
                    documentType: doc.documentType,
                    fileName: doc.fileName,
                    storagePath: doc.fileUrl,
                    uploadedAt: doc.uploadedAt,
                  ),
              ],
            ),
          );
        }
      } catch (_) {
        // Keep Firestore claims visible even if Supabase table query fails
      }
    }

    return FirestoreClaimService._(
      collection,
      documentIds,
      motorClaimIds,
      claims,
    );
  }

  @override
  Future<bool> updateStatus(
    String claimId,
    ClaimStatus expected,
    ClaimStatus next,
  ) async {
    if (!reviewOptions(expected).contains(next)) {
      return false;
    }

    // Motor Claim stored in Supabase PostgreSQL
    if (_motorClaimIds.contains(claimId)) {
      final existing = findClaim(claimId);
      if (existing == null || existing.status != expected) return false;

      final mappedStatus = common_status.ClaimStatus.fromString(next.value);
      await MotorClaimSupabaseService.instance.updateClaimStatusInSupabase(
        claimId,
        mappedStatus,
        approvedAmount: next == ClaimStatus.approved
            ? existing.claimAmount.toDouble()
            : null,
      );

      final updated = existing.withStatus(next);
      if (!_disposed) {
        replaceClaim(claimId, updated);
      }
      await MotorClaimService().refreshClaims();
      return true;
    }

    // Medical / Firestore Claim stored in Firestore `claims`
    final documentId = _documentIds[claimId];
    if (documentId == null) {
      return false;
    }

    final reference = _collection.doc(documentId);
    final (saved, latest) = await _collection.firestore.runTransaction((
      transaction,
    ) async {
      final snapshot = await transaction.get(reference);
      final data = snapshot.data();
      if (data == null) return (false, null);
      final claim = _decodeFirestore(documentId, data);
      if (claim.claimId != claimId || claim.status != expected) {
        return (false, claim);
      }
      transaction.update(reference, {'status': next.value});
      return (true, claim.withStatus(next));
    });

    if (!_disposed) {
      replaceClaim(claimId, latest?.claimId == claimId ? latest : null);
    }
    return saved;
  }

  static ClaimStatus _fromValue(String? raw) {
    for (final s in ClaimStatus.values) {
      if (s.value.toLowerCase() == (raw ?? '').trim().toLowerCase()) {
        return s;
      }
    }
    return ClaimStatus.submitted;
  }

  static Claim _decodeFirestore(String documentId, Map<String, dynamic> data) =>
      Claim(
        claimId: data['claimId'] as String? ?? documentId,
        userId: data['userId'] as String? ?? '',
        policyId: data['policyId'] as String? ?? '',
        claimType: data['claimType'] as String? ?? 'Medical',
        claimAmount: (data['claimAmount'] as num?) ?? 0,
        description: _cleanDescription(data['description'] as String? ?? ''),
        status: _fromValue(data['status'] as String?),
        createdAt: _date(data['createdAt']),
        documents: [
          for (final item in (data['documents'] as List? ?? const []))
            if (item is Map)
              ClaimDocument(
                documentId: (item['documentId'] as String?) ?? '',
                documentType: (item['documentType'] as String?) ?? 'Document',
                fileName: (item['fileName'] as String?) ?? 'attachment',
                storagePath: (item['storagePath'] as String?) ?? '',
                uploadedAt: _date(item['uploadedAt']),
              ),
        ],
      );

  static String _cleanDescription(String raw) {
    if (raw.startsWith('[Medical Claim]')) {
      return raw.replaceFirst('[Medical Claim]', '').trim();
    }
    return raw;
  }

  static DateTime _date(Object? value) => switch (value) {
    Timestamp timestamp => timestamp.toDate(),
    DateTime dt => dt,
    String text => DateTime.tryParse(text) ?? DateTime.now(),
    _ => DateTime.now(),
  };
}
