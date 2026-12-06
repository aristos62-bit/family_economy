// ============================================================
// FILE: transaction_write_policy_test.dart
// Path: test/unit/core/utils/transaction_write_policy_test.dart
// Ρόλος: Καθαρές αποφάσεις διαγραφής/επεξεργασίας κίνησης (AUD-039).
// Χωρίς Firebase / widgets.
// ============================================================

import 'package:flutter_test/flutter_test.dart';

import 'package:family_economy/core/utils/transaction_write_policy.dart';

void main() {
  group('TransactionWritePolicy — εκκρεμής προγραμματισμένη', () {
    test('is_scheduled && !is_executed → pending', () {
      expect(
        TransactionWritePolicy.isPendingScheduled(
          isScheduled: true,
          isExecuted: false,
        ),
        isTrue,
      );
    });

    test('is_scheduled && is_executed → όχι pending', () {
      expect(
        TransactionWritePolicy.isPendingScheduled(
          isScheduled: true,
          isExecuted: true,
        ),
        isFalse,
      );
    });
  });

  group('deleteDecision — τερματικές καταστάσεις', () {
    TransactionDeleteDecision decide({
      bool exists = true,
      bool isDeleted = false,
      bool isScheduled = false,
      bool isExecuted = false,
      bool hasPeerPointer = false,
      TransactionPeerState peerState = TransactionPeerState.notApplicable,
    }) {
      return TransactionWritePolicy.deleteDecision(
        exists: exists,
        isDeleted: isDeleted,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        hasPeerPointer: hasPeerPointer,
        peerState: peerState,
      );
    }

    test('δεν βρέθηκε → notFound', () {
      expect(decide(exists: false), TransactionDeleteDecision.notFound);
    });

    test('ήδη διαγραμμένο → alreadyDeleted', () {
      expect(decide(isDeleted: true), TransactionDeleteDecision.alreadyDeleted);
    });

    test('εκκρεμής προγραμματισμένη → scheduledPending', () {
      expect(
        decide(isScheduled: true),
        TransactionDeleteDecision.scheduledPending,
      );
    });
  });

  group('deleteDecision — ζεύγος', () {
    TransactionDeleteDecision decide({
      bool hasPeerPointer = false,
      TransactionPeerState peerState = TransactionPeerState.notApplicable,
    }) {
      return TransactionWritePolicy.deleteDecision(
        exists: true,
        isDeleted: false,
        isScheduled: false,
        isExecuted: false,
        hasPeerPointer: hasPeerPointer,
        peerState: peerState,
      );
    }

    test('ενεργό peer → deletePair', () {
      expect(
        decide(
          hasPeerPointer: true,
          peerState: TransactionPeerState.active,
        ),
        TransactionDeleteDecision.deletePair,
      );
    });

    test('pointer σε ανύπαρκτο peer → tombstone', () {
      expect(
        decide(
          hasPeerPointer: true,
          peerState: TransactionPeerState.missing,
        ),
        TransactionDeleteDecision.deleteSelfAndTombstonePeer,
      );
    });

    test('legacy group χωρίς peer → inconsistentPair', () {
      expect(
        decide(peerState: TransactionPeerState.missing),
        TransactionDeleteDecision.inconsistentPair,
      );
    });

    test('διαγραμμένο peer → deleteSelfOnly', () {
      expect(
        decide(peerState: TransactionPeerState.deleted),
        TransactionDeleteDecision.deleteSelfOnly,
      );
    });

    test('ορφανό (χωρίς pointer/group) → deleteSelfOnly', () {
      expect(
        decide(peerState: TransactionPeerState.none),
        TransactionDeleteDecision.deleteSelfOnly,
      );
    });

    test('ασυνεπές peer → inconsistentPair', () {
      expect(
        decide(peerState: TransactionPeerState.inconsistent),
        TransactionDeleteDecision.inconsistentPair,
      );
    });
  });

  group('editDecision', () {
    TransactionEditDecision decide({
      bool exists = true,
      bool isDeleted = false,
      bool isScheduled = false,
      bool isExecuted = false,
      TransactionPeerState peerState = TransactionPeerState.notApplicable,
    }) {
      return TransactionWritePolicy.editDecision(
        exists: exists,
        isDeleted: isDeleted,
        isScheduled: isScheduled,
        isExecuted: isExecuted,
        peerState: peerState,
      );
    }

    test('δεν βρέθηκε → notFound', () {
      expect(decide(exists: false), TransactionEditDecision.notFound);
    });

    test('ήδη διαγραμμένο → alreadyDeleted', () {
      expect(decide(isDeleted: true), TransactionEditDecision.alreadyDeleted);
    });

    test('εκκρεμής προγραμματισμένη → scheduledPending', () {
      expect(decide(isScheduled: true), TransactionEditDecision.scheduledPending);
    });

    test('ενεργό peer → editPair', () {
      expect(
        decide(peerState: TransactionPeerState.active),
        TransactionEditDecision.editPair,
      );
    });

    test('μη μεταφορά → editSelfOnly', () {
      expect(decide(), TransactionEditDecision.editSelfOnly);
    });

    test('ορφανό → editSelfOnly', () {
      expect(
        decide(peerState: TransactionPeerState.none),
        TransactionEditDecision.editSelfOnly,
      );
    });

    test('peer deleted/missing/inconsistent → inconsistentPair', () {
      for (final state in <TransactionPeerState>[
        TransactionPeerState.deleted,
        TransactionPeerState.missing,
        TransactionPeerState.inconsistent,
      ]) {
        expect(
          decide(peerState: state),
          TransactionEditDecision.inconsistentPair,
          reason: '$state',
        );
      }
    });
  });

  group('onlineTimeout', () {
    test('είναι 12 δευτερόλεπτα', () {
      expect(
        TransactionWritePolicy.onlineTimeout,
        const Duration(seconds: 12),
      );
    });
  });
}
