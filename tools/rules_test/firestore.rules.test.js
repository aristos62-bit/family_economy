// ============================================================
// FILE: firestore.rules.test.js
// Path: tools/rules_test/firestore.rules.test.js
// Ρόλος: Emulator tests για SEC-006b (parentActive), SEC-007
//        (field validation) και SEC-008 (ανενεργό — ανοιχτή εγγραφή).
// Τρέχει με: npm run test:rules
// ============================================================

const fs = require('fs');
const path = require('path');
const firebase = require('firebase/compat/app');
require('firebase/compat/firestore');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');

const PROJECT_ID = 'demo-family-economy';
const RULES = fs.readFileSync(
  path.resolve(__dirname, '../../firestore.rules'),
  'utf8',
);
const UID = 'user1';
const OTHER = 'user2';
const EMAIL = 'user1@example.com';

let testEnv;
let passed = 0;

function db(uid, email = EMAIL) {
  return testEnv.authenticatedContext(uid, { email }).firestore();
}

async function seed(userId, data) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx.firestore().collection('users').doc(userId).set(data);
  });
}

async function seedDoc(userId, collection, id, data) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .collection('users')
      .doc(userId)
      .collection(collection)
      .doc(id)
      .set(data);
  });
}

async function seedAllowlist(email) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .collection('access_allowlist')
      .doc(email.toLowerCase())
      .set({ added: true });
  });
}

function rootPayload() {
  return {
    user_id: UID,
    email: EMAIL,
    onboarding_completed: false,
    created_at: new Date(),
    updated_at: new Date(),
    deleted: false,
  };
}

function txPayload(overrides = {}) {
  return {
    user_id: UID,
    amount: 1,
    deleted: false,
    updated_at: new Date(),
    notes: null,
    ...overrides,
  };
}

function accountPayload() {
  return {
    user_id: UID,
    name: 'Κύριος',
    initial_balance: 0,
    current_balance: 10,
    currency: 'EUR',
    is_active: true,
    display_order: 0,
    icon_index: 0,
    created_at: new Date(),
    updated_at: new Date(),
    deleted: false,
  };
}

// Ίδιο σχήμα με BudgetModel.toMap() (budget_model.dart:118-139).
function budgetPayload(overrides = {}) {
  return {
    user_id: UID,
    name: 'Φαγητό',
    budget_type: 'category',
    category_id: 'cat1',
    subcategory_id: null,
    account_id: 'acc1',
    period_type: 'monthly',
    start_date: '2026-11-01',
    end_date: '2026-11-30',
    amount: 100,
    currency: 'EUR',
    alert_threshold: 80,
    allow_overspend: false,
    is_active: true,
    created_at: new Date(),
    updated_at: new Date(),
    last_modified_device_id: '',
    deleted: false,
    ...overrides,
  };
}

async function check(name, fn) {
  await testEnv.clearFirestore();
  await fn();
  passed += 1;
  console.log(`PASS  ${name}`);
}

async function main() {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: { rules: RULES, host: '127.0.0.1', port: 8080 },
  });

  try {
    // ── SEC-006b: parentActive (create-only) ────────────────
    await check('create υποσυλλογής με ενεργό root -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .add(txPayload()),
      );
    });

    await check('create με deleted:true -> deny', async () => {
      await seed(UID, { deleted: true });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .add(txPayload()),
      );
    });

    await check('create χωρίς root doc -> deny', async () => {
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .add(txPayload()),
      );
    });

    await check('delete υποσυλλογής με deleted:true -> allow (cascade)', async () => {
      await seed(UID, { deleted: true });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .delete(),
      );
    });

    // ── SEC-008: access_allowlist ───────────────────────────
    await check('root create με allow-list + πλήρες payload -> allow', async () => {
      await seedAllowlist(EMAIL);
      await assertSucceeds(
        db(UID).collection('users').doc(UID).set(rootPayload()),
      );
    });

    await check('root create χωρίς allow-list -> allow (SEC-008 ανενεργό)', async () => {
      await assertSucceeds(
        db(UID).collection('users').doc(UID).set(rootPayload()),
      );
    });

    await check('marker create 2 πεδίων χωρίς allow-list -> allow', async () => {
      await assertSucceeds(
        db(UID).collection('users').doc(UID).set({
          deleted: true,
          deleted_at: new Date(),
        }),
      );
    });

    await check('marker create χωρίς deleted_at -> deny', async () => {
      await seedAllowlist(EMAIL);
      await assertFails(
        db(UID).collection('users').doc(UID).set({ deleted: true }),
      );
    });

    await check('create σε ξένο uid -> deny', async () => {
      await seed(OTHER, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(OTHER)
          .collection('transactions')
          .add(txPayload()),
      );
    });

    // ── SEC-007: field validation ───────────────────────────
    await check('account update με increment + serverTimestamp -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'accounts', 'a1', accountPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('accounts')
          .doc('a1')
          .update({
            current_balance: firebase.firestore.FieldValue.increment(5),
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('account create με λάθος τύπο (name: number) -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('accounts')
          .doc('a2')
          .set({ ...accountPayload(), name: 123 }),
      );
    });

    await check('marker create 3 πεδίων -> allow', async () => {
      await assertSucceeds(
        db(UID).collection('users').doc(UID).set({
          deleted: true,
          deleted_at: new Date(),
          updated_at: new Date(),
        }),
      );
    });

    await check('root create με λάθος τύπο (onboarding_completed string) -> deny', async () => {
      await seedAllowlist(EMAIL);
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .set({ ...rootPayload(), onboarding_completed: 'yes' }),
      );
    });

    await check('budget create με λάθος τύπο (amount string) -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b-bad')
          .set(budgetPayload({ amount: '100' })),
      );
    });

    await check('έξοδος από deleted χωρίς allow-list -> allow (SEC-008 ανενεργό)', async () => {
      await seed(UID, { deleted: true });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ deleted: false }),
      );
    });

    await check('update legacy doc με διαφορετικό user_id -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        'legacy1',
        txPayload({ user_id: 'legacy-user' }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('legacy1')
          .update({ notes: 'νέα σημείωση' }),
      );
    });

    await check('tombstone μεταφοράς 3 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't2', txPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t2')
          .update({
            deleted: true,
            annulled_by_account_deleted: 'acc1',
            updated_at: new Date(),
          }),
      );
    });

    await check('saveBudgetBatch payload (toMap) -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .set(budgetPayload()),
      );
    });

    await check('stats4 payload (total budget) -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b2')
          .set(
            budgetPayload({
              budget_type: 'total',
              category_id: null,
              subcategory_id: null,
              account_id: null,
              allow_overspend: true,
            }),
          ),
      );
    });

    await check('notes 600 χαρακτήρες -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t3')
          .set(txPayload({ notes: 'x'.repeat(600) })),
      );
    });

    // ── E107: settings update με guard γονέα ────────────────
    await check('settings update με ενεργό root -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'settings', 'oil_tank', { dim1: 1 });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set({ dim1: 2 }, { merge: true }),
      );
    });

    await check('settings update με deleted:true -> deny', async () => {
      await seed(UID, { deleted: true });
      await seedDoc(UID, 'settings', 'oil_tank', { dim1: 1 });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set({ dim1: 2 }, { merge: true }),
      );
    });

    // ── E108: tombstone ως create (σκέλος που λείπει) ───────
    const tombstone = () => ({
      deleted: true,
      updated_at: firebase.firestore.FieldValue.serverTimestamp(),
    });

    await check('διαγραφή μεταφοράς με σκέλος που λείπει -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 'leg', txPayload());
      const store = db(UID);
      const col = store.collection('users').doc(UID).collection('transactions');
      const batch = store.batch();
      batch.set(col.doc('leg'), tombstone(), { merge: true });
      batch.set(col.doc('missing'), tombstone(), { merge: true });
      await assertSucceeds(batch.commit());
    });

    await check('tombstone create με annulled marker -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('missing')
          .set(
            { ...tombstone(), annulled_by_account_deleted: 'acc1' },
            { merge: true },
          ),
      );
    });

    await check('tombstone create με επιπλέον πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('missing')
          .set({ ...tombstone(), notes: 'x' }),
      );
    });

    await check('ελλιπές create με deleted:false -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('missing')
          .set({ ...tombstone(), deleted: false }),
      );
    });

    console.log(`\n${passed} checks passed`);
  } finally {
    await testEnv.cleanup();
  }
}

main().catch((error) => {
  console.error(error);
  process.exit(1);
});
