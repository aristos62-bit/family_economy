// ============================================================
// FILE: firestore.rules.test.js
// Path: tools/rules_test/firestore.rules.test.js
// Ρόλος: Emulator tests για SEC-006b (parentActive), SEC-007
//        (field validation), SEC-008 (ανενεργό — ανοιχτή εγγραφή),
//        AUD-006a (όρια ποσών, αφαίρεση πεδίων), AUD-006b
//        (enum/τύποι κινήσεων) και AUD-006c (root allow-list,
//        marker delete, created_at immutable).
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

async function seedSubDoc(userId, categoryId, subcategoryId, data) {
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    await ctx
      .firestore()
      .collection('users')
      .doc(userId)
      .collection('categories')
      .doc(categoryId)
      .collection('subcategories')
      .doc(subcategoryId)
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
    uuid: UID,
    user_id: UID,
    username: 'user1',
    email: EMAIL,
    display_name: '',
    is_guest: false,
    auth_provider: 'password',
    default_currency: 'EUR',
    preferred_language: 'el',
    fingerprint_enabled: false,
    biometric_mode: 'always',
    onboarding_completed: false,
    schema_version: 1,
    schema_updated_at: new Date(),
    last_sync_at: new Date(),
    created_at: new Date(),
    updated_at: new Date(),
    last_modified_device_id: '',
    deleted: false,
  };
}

function txPayload(overrides = {}) {
  return {
    user_id: UID,
    account_id: 'acc1',
    transaction_type: 'expense',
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

// ── AUD-006d payloads (ίδια σχήματα με τους Dart writers) ──
function tagPayload(overrides = {}) {
  return {
    user_id: UID,
    name: 'Tag 1',
    color: '#6750A4',
    created_at: new Date(),
    updated_at: new Date(),
    deleted: false,
    ...overrides,
  };
}

function notificationPayload(overrides = {}) {
  return {
    user_id: UID,
    device_id: null,
    type: 'reminder',
    title: 'Υπενθύμιση',
    message: 'Μήνυμα',
    scheduled_for: new Date(),
    related_id: null,
    related_type: null,
    delivered_at: null,
    read_at: null,
    dismissed_at: null,
    created_at: new Date(),
    updated_at: new Date(),
    last_modified_device_id: null,
    deleted: false,
    is_recurring: false,
    frequency: null,
    frequency_interval: null,
    skip_weekends: false,
    series_id: null,
    occurrence_index: null,
    recurring_end_at: null,
    max_occurrences: null,
    ...overrides,
  };
}

function oilTankPayload(overrides = {}) {
  return {
    tank_type: 'rectangular',
    dim1_cm: 100,
    dim2_cm: 50,
    dim3_cm: 40,
    length_cm: 100,
    width_cm: 50,
    height_cm: 40,
    current_height_cm: 20,
    last_order_liters: 0,
    price_per_liter: 0,
    show_future_as_height: true,
    avg_cost_per_liter: 0,
    liters_at_last_purchase: 0,
    last_purchase_date: null,
    last_usage_end_date: null,
    dimensions_by_type: {},
    ...overrides,
  };
}

function oilPurchasePayload(overrides = {}) {
  return {
    purchase_date: new Date().toISOString(),
    price_per_liter: 1.5,
    liters: 20,
    created_at: new Date().toISOString(),
    ...overrides,
  };
}

function categoryCorePayload(overrides = {}) {
  return {
    user_id: UID,
    name: 'Κατηγορία',
    type: 'expense',
    is_system: false,
    hidden: false,
    display_order: 1,
    created_at: new Date(),
    updated_at: new Date(),
    deleted: false,
    ...overrides,
  };
}

// Onboarding: 11 πεδία (χωρίς uuid).
function onboardingCategoryPayload(overrides = {}) {
  return {
    ...categoryCorePayload(),
    icon_index: 0,
    color: '#4CAF50',
    ...overrides,
  };
}

// UI: 12 πεδία (uuid + icon_index + color:null).
function uiCategoryPayload(overrides = {}) {
  return {
    ...onboardingCategoryPayload(),
    uuid: 'cat-ui',
    color: null,
    ...overrides,
  };
}

// Transfer: 12 πεδία (icon_index:null + last_modified_device_id).
function transferCategoryPayload(overrides = {}) {
  return {
    ...onboardingCategoryPayload(),
    name: 'Μεταφορά',
    type: 'transfer',
    icon_index: null,
    color: '#0277BD',
    is_system: true,
    hidden: true,
    display_order: 999,
    last_modified_device_id: '',
    ...overrides,
  };
}

function subcategoryPayload(overrides = {}) {
  return {
    user_id: UID,
    category_id: 'cat1',
    name: 'Υποκατηγορία',
    is_system: false,
    hidden: false,
    display_order: 1,
    created_at: new Date(),
    updated_at: new Date(),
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
          deleted_at: firebase.firestore.FieldValue.serverTimestamp(),
        }),
      );
    });

    await check('marker create χωρίς deleted_at -> deny', async () => {
      await seedAllowlist(EMAIL);
      await assertFails(
        db(UID).collection('users').doc(UID).set({ deleted: true }),
      );
    });

    // ── AUD-006c: root create allow-list & τύποι ───────────
    await check('root create με άγνωστο πεδίο -> deny', async () => {
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .set({ ...rootPayload(), extra_field: 1 }),
      );
    });

    await check('root create με schema_version string -> deny', async () => {
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .set({ ...rootPayload(), schema_version: '1' }),
      );
    });

    await check('root create με schema_updated_at string -> deny', async () => {
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .set({ ...rootPayload(), schema_updated_at: '2026-01-01' }),
      );
    });

    await check('root create χωρίς created_at -> deny', async () => {
      const { created_at, ...rest } = rootPayload();
      await assertFails(
        db(UID).collection('users').doc(UID).set(rest),
      );
    });

    await check('root create χωρίς onboarding_completed -> deny', async () => {
      const { onboarding_completed, ...rest } = rootPayload();
      await assertFails(
        db(UID).collection('users').doc(UID).set(rest),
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

    await check('E149 scoped budget payload -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b-scope')
          .set(
            budgetPayload({
              account_id: null,
              included_account_ids: ['acc1', 'acc2'],
              included_subcategory_ids: ['sub1'],
            }),
          ),
      );
    });

    await check('E149 included_account_ids >100 -> deny', async () => {
      await seed(UID, { deleted: false });
      const ids = Array.from({ length: 101 }, (_, i) => `acc${i}`);
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b-scope-bad')
          .set(budgetPayload({ included_account_ids: ids })),
      );
    });

    await check('E149 included_subcategory_ids not list -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b-scope-bad2')
          .set(budgetPayload({ included_subcategory_ids: 'sub1' })),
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
      await seedDoc(UID, 'settings', 'oil_tank', { current_height_cm: 1 });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set({ current_height_cm: 2 }, { merge: true }),
      );
    });

    await check('settings update με deleted:true -> deny', async () => {
      await seed(UID, { deleted: true });
      await seedDoc(UID, 'settings', 'oil_tank', { current_height_cm: 1 });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set({ current_height_cm: 2 }, { merge: true }),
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

    // AUD-033 review: offline transfer edit fast-path (set(merge) partial
    // payload χωρίς deleted/transaction_type/account_id) σε purged doc που
    // λείπει → create χωρίς έγκυρο branch → deny.
    await check('transfer edit set(merge) partial payload σε missing doc -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('missing')
          .set(
            {
              amount: -5,
              date: new Date(),
              updated_at: firebase.firestore.FieldValue.serverTimestamp(),
              notes: 'x',
            },
            { merge: true },
          ),
      );
    });

    // ── AUD-006a: όρια ποσών & αφαίρεση πεδίων ──────────────
    await check('budget create amount:-5 -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b-neg')
          .set(budgetPayload({ amount: -5 })),
      );
    });

    await check('budget update amount:-5 -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'budgets', 'b1', budgetPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .update({ amount: -5 }),
      );
    });

    await check('budget update amount:0 -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'budgets', 'b1', budgetPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .update({ amount: 0 }),
      );
    });

    await check('budget update αφαίρεση amount -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'budgets', 'b1', budgetPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .update({ amount: firebase.firestore.FieldValue.delete() }),
      );
    });

    await check('saveBudgetBatch: set(merge) πλήρες toMap σε υπάρχον -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'budgets', 'b1', budgetPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .set(budgetPayload({ amount: 150 }), { merge: true }),
      );
    });

    await check('stats4: set(merge) με amount 0 σε υπάρχον -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'budgets', 'b1', budgetPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('budgets')
          .doc('b1')
          .set(budgetPayload({ amount: 0 }), { merge: true }),
      );
    });

    // ── E120: έλεγχος αναφορών κίνησης ──────────────────────
    await check('transaction create με ενεργή κατηγορία+υποκατηγορία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await seedSubDoc(UID, 'cat1', 'sub1', subcategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-ref')
          .set(txPayload({ category_id: 'cat1', subcategory_id: 'sub1' })),
      );
    });

    await check('transaction create με hidden κατηγορία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ hidden: true }),
      );
      await seedSubDoc(UID, 'cat1', 'sub1', subcategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-hidden')
          .set(txPayload({ category_id: 'cat1', subcategory_id: 'sub1' })),
      );
    });

    await check('transaction create με deleted κατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-del-cat')
          .set(txPayload({ category_id: 'cat1' })),
      );
    });

    await check('transaction create με deleted υποκατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await seedSubDoc(
        UID,
        'cat1',
        'sub1',
        subcategoryPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-del-sub')
          .set(txPayload({ category_id: 'cat1', subcategory_id: 'sub1' })),
      );
    });

    await check('transaction create με missing κατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-missing-cat')
          .set(txPayload({ category_id: 'cat-missing' })),
      );
    });

    await check('transaction create χωρίς category_id (legacy) -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-legacy')
          .set(txPayload()),
      );
    });

    await check('transfer create με missing category (exempt) -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-transfer')
          .set(
            txPayload({
              transaction_type: 'transfer',
              category_id: 'cat-missing',
            }),
          ),
      );
    });

    await check('transaction update αναφοράς σε deleted κατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await seedDoc(
        UID,
        'categories',
        'cat2',
        onboardingCategoryPayload({ deleted: true }),
      );
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ category_id: 'cat1' }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ category_id: 'cat2' }),
      );
    });

    await check('transaction update ποσού με ίδια deleted αναφορά (legacy) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ deleted: true }),
      );
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ category_id: 'cat1' }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ amount: 5 }),
      );
    });

    await check('transaction update αναφοράς σε ενεργή κατηγορία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await seedDoc(UID, 'categories', 'cat2', onboardingCategoryPayload());
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ category_id: 'cat1' }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ category_id: 'cat2', subcategory_id: null }),
      );
    });

    await check('transaction create amount:0 -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-zero')
          .set(txPayload({ amount: 0 })),
      );
    });

    await check('transaction update amount:0 -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ amount: 0 }),
      );
    });

    await check('transaction update amount:1e13 -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ amount: 10000000000000 }),
      );
    });

    await check('transaction update αφαίρεση deleted -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ deleted: firebase.firestore.FieldValue.delete() }),
      );
    });

    await check('account create current_balance:2e9 -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('accounts')
          .doc('a-big')
          .set({ ...accountPayload(), current_balance: 2000000000 }),
      );
    });

    await check('account update αφαίρεση current_balance -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'accounts', 'a1', accountPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('accounts')
          .doc('a1')
          .update({
            current_balance: firebase.firestore.FieldValue.delete(),
          }),
      );
    });

    await check('account restore (delete archived_at) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'accounts', 'a1', {
        ...accountPayload(),
        deleted: true,
        is_active: false,
        archived_at: new Date(),
      });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('accounts')
          .doc('a1')
          .update({
            deleted: false,
            is_active: true,
            archived_at: firebase.firestore.FieldValue.delete(),
            current_balance: 100,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('transaction restore (delete annulled) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ annulled_by_account_deleted: 'acc1' }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            deleted: false,
            annulled_by_account_deleted:
              firebase.firestore.FieldValue.delete(),
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    // ── AUD-039: διαγραμμένο doc — μόνο un-delete / marker cleanup ──
    await check('transaction deleted: un-delete χωρίς marker -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ deleted: true }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ deleted: false }),
      );
    });

    await check('transaction deleted+marker: un-delete + cleanup -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          deleted: true,
          annulled_by_account_deleted: 'acc1',
        }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            deleted: false,
            annulled_by_account_deleted:
              firebase.firestore.FieldValue.delete(),
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('transaction deleted+marker: cleanup μόνο marker -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          deleted: true,
          annulled_by_account_deleted: 'acc1',
        }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            annulled_by_account_deleted:
              firebase.firestore.FieldValue.delete(),
          }),
      );
    });

    await check('transaction deleted: δεύτερο soft delete -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            deleted: true,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('transaction deleted+marker: δεύτερο soft delete -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          deleted: true,
          annulled_by_account_deleted: 'acc1',
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            deleted: true,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('transaction deleted: un-delete με αλλαγή ποσού -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ deleted: false, amount: 5 }),
      );
    });

    await check('transaction deleted: μόνο notes -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ notes: 'αλλαγή' }),
      );
    });

    await check('transaction deleted+marker: cleanup με αλλαγή ποσού -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          deleted: true,
          annulled_by_account_deleted: 'acc1',
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            annulled_by_account_deleted:
              firebase.firestore.FieldValue.delete(),
            amount: 5,
          }),
      );
    });

    await check('transaction deleted χωρίς marker: cleanup marker -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            annulled_by_account_deleted:
              firebase.firestore.FieldValue.delete(),
          }),
      );
    });

    await check('transaction deleted: un-delete + marker delete χωρίς να σβηστεί marker -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          deleted: true,
          annulled_by_account_deleted: 'acc1',
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ deleted: false }),
      );
    });

    await check('transaction active: κανονική επεξεργασία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            amount: 5,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('root update αφαίρεση last_sync_at -> deny', async () => {
      await seed(UID, {
        ...rootPayload(),
        last_sync_at: new Date(),
      });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ last_sync_at: firebase.firestore.FieldValue.delete() }),
      );
    });

    // ── AUD-006c: root update allow-list & marker delete ───
    await check('root update επιτρεπτού πεδίου (display_name) -> allow', async () => {
      await seed(UID, rootPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ display_name: 'Νέο όνομα' }),
      );
    });

    await check('root update immutable created_at -> deny', async () => {
      await seed(UID, rootPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ created_at: new Date(Date.now() + 60000) }),
      );
    });

    await check('root update άγνωστου πεδίου -> deny', async () => {
      await seed(UID, rootPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ extra_field: 1 }),
      );
    });

    await check('root update deleted:true χωρίς deleted_at -> deny', async () => {
      await seed(UID, rootPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ deleted: true }),
      );
    });

    await check('root update deleted:true με deleted_at -> allow', async () => {
      await seed(UID, rootPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({
            deleted: true,
            deleted_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('root update schema_version string -> deny', async () => {
      await seed(UID, rootPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .update({ schema_version: '2' }),
      );
    });

    await check('root delete χωρίς marker -> deny', async () => {
      await seed(UID, rootPayload());
      await assertFails(
        db(UID).collection('users').doc(UID).delete(),
      );
    });

    await check('root delete με marker -> allow', async () => {
      await seed(UID, {
        deleted: true,
        deleted_at: new Date(),
      });
      await assertSucceeds(
        db(UID).collection('users').doc(UID).delete(),
      );
    });

    await check('root delete δεύτερη φορά -> deny (AUD-058)', async () => {
      await seed(UID, {
        deleted: true,
        deleted_at: new Date(),
      });
      await assertSucceeds(
        db(UID).collection('users').doc(UID).delete(),
      );
      // Το doc δεν υπάρχει πια -> το resource είναι null -> deny. Γι' αυτό
      // η finalizeDeletion δεν πρέπει να ξαναδιαγράφει το root.
      await assertFails(
        db(UID).collection('users').doc(UID).delete(),
      );
    });

    await check('marker create με deleted_at string -> deny', async () => {
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .set({ deleted: true, deleted_at: '2026-01-01' }),
      );
    });

    // ── AUD-006b: enum & τύποι κινήσεων ─────────────────────
    await check('create transaction_type:income -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-income')
          .set(txPayload({ transaction_type: 'income' })),
      );
    });

    await check('create transaction_type:bogus -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-bogus')
          .set(txPayload({ transaction_type: 'bogus' })),
      );
    });

    await check('create χωρίς transaction_type -> deny', async () => {
      await seed(UID, { deleted: false });
      const { transaction_type: _omit, ...noType } = txPayload();
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-notype')
          .set(noType),
      );
    });

    await check('create account_id:123 -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-badacc')
          .set(txPayload({ account_id: 123 })),
      );
    });

    await check('create account_id:"" -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-emptyacc')
          .set(txPayload({ account_id: '' })),
      );
    });

    await check('scheduled create (is_scheduled:true) -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-sched')
          .set(
            txPayload({
              is_scheduled: true,
              is_executed: false,
              scheduled_for_date: new Date(),
            }),
          ),
      );
    });

    await check('create is_scheduled:"yes" -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-badsched')
          .set(txPayload({ is_scheduled: 'yes' })),
      );
    });

    await check('create is_executed:1 -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t-badexec')
          .set(txPayload({ is_executed: 1 })),
      );
    });

    await check('update transaction_type:bogus -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ transaction_type: 'bogus' }),
      );
    });

    await check('update transaction_type:income -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ transaction_type: 'income' }),
      );
    });

    await check('update account_id:acc2 -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ account_id: 'acc2' }),
      );
    });

    await check('update account_id:null σε doc με string -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ account_id: null }),
      );
    });

    await check('update account_id:null σε legacy doc χωρίς account_id -> allow', async () => {
      await seed(UID, { deleted: false });
      const { account_id: _omitAcc, ...legacy } = txPayload();
      await seedDoc(UID, 'transactions', 'legacy', legacy);
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('legacy')
          .update({ account_id: null, notes: 'legacy edit' }),
      );
    });

    await check('execution update (is_executed:true) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: true,
          is_executed: false,
          scheduled_for_date: new Date(),
        }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            is_executed: true,
            is_scheduled: false,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('execution future scheduled_for_date -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: true,
          is_executed: false,
          scheduled_for_date: new Date(Date.now() + 24 * 60 * 60 * 1000),
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            is_executed: true,
            is_scheduled: false,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('executed doc is_scheduled false->true -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: false,
          is_executed: true,
          scheduled_for_date: new Date(),
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ is_scheduled: true }),
      );
    });

    await check('executed doc is_executed true->false -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: false,
          is_executed: true,
          scheduled_for_date: new Date(),
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ is_executed: false }),
      );
    });

    await check('scheduled_for_date backwards -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: true,
          is_executed: false,
          scheduled_for_date: new Date(),
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            scheduled_for_date: new Date(Date.now() - 24 * 60 * 60 * 1000),
          }),
      );
    });

    // ── AUD-045: reschedule αποτυχημένης προγραμματισμένης κίνησης ──
    const failedScheduledTx = {
      is_scheduled: true,
      is_executed: false,
      deleted: false,
      scheduled_for_date: new Date(Date.now() - 48 * 60 * 60 * 1000),
      execution_failed: true,
      execution_failed_reason: 'insufficient_balance',
      execution_failed_at: new Date(Date.now() - 24 * 60 * 60 * 1000),
    };
    const rescheduleUpdate = () => ({
      date: new Date(Date.now() + 48 * 60 * 60 * 1000),
      scheduled_for_date: new Date(Date.now() + 48 * 60 * 60 * 1000),
      execution_failed: false,
      execution_failed_reason: null,
      execution_failed_at: null,
      updated_at: firebase.firestore.FieldValue.serverTimestamp(),
    });

    await check('AUD-045 reschedule failed με μελλοντική ημερομηνία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload(failedScheduledTx));
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update(rescheduleUpdate()),
      );
    });

    await check('AUD-045 clear execution_failed χωρίς αλλαγή ημερομηνίας -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload(failedScheduledTx));
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            execution_failed: false,
            execution_failed_reason: null,
            execution_failed_at: null,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('AUD-045 clear execution_failed με παρελθοντική ημερομηνία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload(failedScheduledTx));
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            ...rescheduleUpdate(),
            date: new Date(Date.now() - 12 * 60 * 60 * 1000),
            scheduled_for_date: new Date(Date.now() - 12 * 60 * 60 * 1000),
          }),
      );
    });

    await check('AUD-045 clear execution_failed χωρίς καθαρισμό reason/at -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload(failedScheduledTx));
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            ...rescheduleUpdate(),
            execution_failed_reason: 'insufficient_balance',
          }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            ...rescheduleUpdate(),
            execution_failed_at: new Date(),
          }),
      );
    });

    await check('AUD-045 clear execution_failed σε executed doc -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          ...failedScheduledTx,
          is_executed: true,
        }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update(rescheduleUpdate()),
      );
    });

    await check('AUD-045 failure update execution_failed true -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: true,
          is_executed: false,
          deleted: false,
          scheduled_for_date: new Date(Date.now() - 24 * 60 * 60 * 1000),
        }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({
            execution_failed: true,
            execution_failed_reason: 'insufficient_balance',
            execution_failed_at:
              firebase.firestore.FieldValue.serverTimestamp(),
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('normal edit executed doc (notes) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'transactions',
        't1',
        txPayload({
          is_scheduled: false,
          is_executed: true,
          scheduled_for_date: new Date(),
        }),
      );
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ notes: 'σημείωση μετά την εκτέλεση' }),
      );
    });

    await check('update is_scheduled:"yes" -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'transactions', 't1', txPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('transactions')
          .doc('t1')
          .update({ is_scheduled: 'yes' }),
      );
    });

    // ── AUD-006d: Tier B validation ────────────────────────

    // TAGS
    await check('tag create 6 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .set(tagPayload()),
      );
    });

    await check('tag create χωρίς color -> deny', async () => {
      await seed(UID, { deleted: false });
      const { color: _omit, ...rest } = tagPayload();
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .set(rest),
      );
    });

    await check('tag create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .set({ ...tagPayload(), priority: 1 }),
      );
    });

    await check('tag update name/color -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'tags', 'tag1', tagPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .update({
            name: 'Νέο tag',
            color: '#000000',
            updated_at: new Date(),
          }),
      );
    });

    await check('tag update με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'tags', 'tag1', tagPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .update({ priority: 1 }),
      );
    });

    await check('tag soft delete -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'tags', 'tag1', tagPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('tags')
          .doc('tag1')
          .update({ deleted: true, updated_at: new Date() }),
      );
    });

    // NOTIFICATIONS
    await check('notification create 23 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .set(notificationPayload()),
      );
    });

    await check('notification create χωρίς scheduled_for -> deny', async () => {
      await seed(UID, { deleted: false });
      const { scheduled_for: _omit, ...rest } = notificationPayload();
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .set(rest),
      );
    });

    await check('notification create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .set({ ...notificationPayload(), priority: 1 }),
      );
    });

    await check('recurring notification create -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .set(
            notificationPayload({
              is_recurring: true,
              frequency: 'weekly',
              frequency_interval: 2,
              skip_weekends: true,
              series_id: 'series1',
              occurrence_index: 0,
              recurring_end_at: new Date(),
              max_occurrences: 5,
            }),
          ),
      );
    });

    await check('notification update 14 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'notifications', 'n1', notificationPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .update({
            title: 'Νέος τίτλος',
            message: 'Νέο μήνυμα',
            scheduled_for: new Date(),
            is_recurring: true,
            frequency: 'daily',
            frequency_interval: 1,
            skip_weekends: true,
            recurring_end_at: new Date(),
            max_occurrences: 3,
            deleted: true,
            delivered_at: new Date(),
            dismissed_at: new Date(),
            read_at: new Date(),
            updated_at: new Date(),
          }),
      );
    });

    await check('notification update με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'notifications', 'n1', notificationPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .update({ priority: 1 }),
      );
    });

    await check('notification batch 3 updates -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'notifications', 'n1', notificationPayload());
      await seedDoc(UID, 'notifications', 'n2', notificationPayload());
      await seedDoc(UID, 'notifications', 'n3', notificationPayload());
      const store = db(UID);
      const col = store
        .collection('users')
        .doc(UID)
        .collection('notifications');
      const batch = store.batch();
      for (const id of ['n1', 'n2', 'n3']) {
        batch.update(col.doc(id), {
          deleted: true,
          updated_at: firebase.firestore.FieldValue.serverTimestamp(),
        });
      }
      await assertSucceeds(batch.commit());
    });

    await check('notification create με frequency:yearly -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('notifications')
          .doc('n1')
          .set(
            notificationPayload({
              is_recurring: true,
              frequency: 'yearly',
              frequency_interval: 1,
              max_occurrences: 2,
            }),
          ),
      );
    });

    // SETTINGS
    await check('oil_tank create 16 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set(oilTankPayload()),
      );
    });

    await check('oil_tank create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set({ ...oilTankPayload(), extra: 1 }),
      );
    });

    await check('oil_tank create με dim1_cm string -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set(oilTankPayload({ dim1_cm: '100' })),
      );
    });

    await check('oil_tank update με ISO updated_at -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'settings', 'oil_tank', oilTankPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set(
            { updated_at: new Date().toISOString() },
            { merge: true },
          ),
      );
    });

    await check('oil_tank dimensions_by_type λάθος σχήμα -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('settings')
          .doc('oil_tank')
          .set(oilTankPayload({ dimensions_by_type: { rectangular: [1, 2] } })),
      );
    });

    await check('άλλο settings doc generic -> allow', async () => {
      await seed(UID, { deleted: false });
      const store = db(UID);
      const doc = store
        .collection('users')
        .doc(UID)
        .collection('settings')
        .doc('theme');
      await assertSucceeds(doc.set({ dark_mode: true }));
      await assertSucceeds(doc.update({ dark_mode: false }));
    });

    // OIL PURCHASES
    await check('oil purchase create 4 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .set(oilPurchasePayload()),
      );
    });

    await check('oil purchase create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .set({ ...oilPurchasePayload(), extra: 1 }),
      );
    });

    await check('oil purchase create με price string -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .set(oilPurchasePayload({ price_per_liter: '1.5' })),
      );
    });

    await check('oil purchase update 3 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'oil_purchases', 'p1', oilPurchasePayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .update({
            purchase_date: new Date().toISOString(),
            price_per_liter: 1.8,
            liters: 25,
          }),
      );
    });

    await check('oil purchase update με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'oil_purchases', 'p1', oilPurchasePayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .update({ extra: 1 }),
      );
    });

    await check('oil purchase hard delete -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'oil_purchases', 'p1', oilPurchasePayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('oil_purchases')
          .doc('p1')
          .delete(),
      );
    });

    // CATEGORIES
    await check('category onboarding create 11 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat-onboard')
          .set(onboardingCategoryPayload()),
      );
    });

    await check('category UI create 12 πεδίων -> allow', async () => {
      await seed(UID, { deleted: false });
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat-ui')
          .set(uiCategoryPayload()),
      );
    });

    await check('transfer category merge (created_at rewrite) -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'transfer', transferCategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('transfer')
          .set(
            {
              ...transferCategoryPayload(),
              created_at: new Date(Date.now() + 60000),
            },
            { merge: true },
          ),
      );
    });

    await check('category create uuid mismatch -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat-a')
          .set(uiCategoryPayload({ uuid: 'cat-b' })),
      );
    });

    await check('category create type:bogus -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .set(onboardingCategoryPayload({ type: 'bogus' })),
      );
    });

    await check('category create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .set({ ...onboardingCategoryPayload(), extra: 1 }),
      );
    });

    await check('category update name/icon -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .update({
            name: 'Νέο όνομα',
            icon_index: 5,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    await check('category update created_at σε μη-transfer -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .update({ created_at: new Date() }),
      );
    });

    await check('category update με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .update({ extra: 1 }),
      );
    });

    await check('category soft delete -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .update({
            deleted: true,
            updated_at: firebase.firestore.FieldValue.serverTimestamp(),
          }),
      );
    });

    // SUBCATEGORIES
    await check('subcategory create σε ενεργή κατηγορία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .set(subcategoryPayload({ icon_index: 0, color: '#81C784' })),
      );
    });

    await check('subcategory create σε deleted κατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ deleted: true }),
      );
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .set(subcategoryPayload()),
      );
    });

    await check('subcategory category_id mismatch -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .set(subcategoryPayload({ category_id: 'cat2' })),
      );
    });

    await check('subcategory create με άγνωστο πεδίο -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .set({ ...subcategoryPayload(), extra: 1 }),
      );
    });

    await check('subcategory update σε deleted κατηγορία -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ deleted: true }),
      );
      await seedSubDoc(UID, 'cat1', 'sub1', subcategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .update({ name: 'Νέο όνομα' }),
      );
    });

    await check('subcategory delete σε deleted κατηγορία -> allow', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(
        UID,
        'categories',
        'cat1',
        onboardingCategoryPayload({ deleted: true }),
      );
      await seedSubDoc(UID, 'cat1', 'sub1', subcategoryPayload());
      await assertSucceeds(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('subcategories')
          .doc('sub1')
          .delete(),
      );
    });

    await check('wildcard άλλης υποσυλλογής -> deny', async () => {
      await seed(UID, { deleted: false });
      await seedDoc(UID, 'categories', 'cat1', onboardingCategoryPayload());
      await assertFails(
        db(UID)
          .collection('users')
          .doc(UID)
          .collection('categories')
          .doc('cat1')
          .collection('other')
          .doc('x')
          .set({ foo: 1 }),
      );
    });

    // DEAD COLLECTIONS (generic παραμένουν)
    await check('dead collection generic create/update -> allow', async () => {
      await seed(UID, { deleted: false });
      const store = db(UID);
      const doc = store
        .collection('users')
        .doc(UID)
        .collection('transaction_splits')
        .doc('s1');
      await assertSucceeds(doc.set({ user_id: UID, amount: 1 }));
      await assertSucceeds(doc.update({ amount: 2 }));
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
