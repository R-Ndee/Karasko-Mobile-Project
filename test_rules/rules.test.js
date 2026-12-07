/**
 * Firestore Security Rules tests untuk Karasko.
 *
 * Dijalankan HANYA terhadap Firebase Emulator Suite (project id demo-*).
 * Tidak menyentuh project production `karasko-app`.
 *
 *   cd test_rules
 *   npx firebase emulators:exec --only firestore --project karasko-rules-test "npm test"
 */
const fs = require('fs');
const path = require('path');
const {
  initializeTestEnvironment,
  assertFails,
  assertSucceeds,
} = require('@firebase/rules-unit-testing');
const {
  doc,
  setDoc,
  updateDoc,
  getDoc,
  getDocs,
  collection,
  query,
  where,
  serverTimestamp,
} = require('firebase/firestore');

const PROJECT_ID = process.env.GCLOUD_PROJECT || 'karasko-rules-test';

const MEMBER = { uid: 'member-1', email: 'member@karasko.test' };
const OTHER = { uid: 'member-2', email: 'other@karasko.test' };
const ADMIN = { uid: 'admin-1', email: 'admin@karasko.test' };

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync(path.join(__dirname, '..', 'firestore.rules'), 'utf8'),
    },
  });
});

after(async () => {
  await testEnv.cleanup();
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  // Seed admin profile + one product, bypassing security rules.
  await testEnv.withSecurityRulesDisabled(async (ctx) => {
    const db = ctx.firestore();
    await setDoc(doc(db, 'users', ADMIN.uid), {
      uid: ADMIN.uid,
      name: 'Admin Karasko',
      fullName: 'Admin Karasko',
      email: ADMIN.email,
      phoneNumber: '',
      phone: '',
      role: 'admin',
      createdAt: new Date(),
    });
    await setDoc(doc(db, 'products', 'p1'), {
      name: 'Es Kopi Susu',
      basePrice: 18000,
      isAvailable: true,
      category: 'Coffee',
    });
  });
});

// Catatan: tokenOptions hanya boleh berisi claim tambahan (email, admin, ...).
// Menyertakan `uid` akan ditolak oleh createMockUserToken versi baru.
const memberDb = () =>
  testEnv.authenticatedContext(MEMBER.uid, { email: MEMBER.email }).firestore();
const otherDb = () =>
  testEnv.authenticatedContext(OTHER.uid, { email: OTHER.email }).firestore();
const adminDb = () =>
  testEnv.authenticatedContext(ADMIN.uid, { email: ADMIN.email }).firestore();
const anonDb = () => testEnv.unauthenticatedContext().firestore();

const validUserDoc = (uid, email, overrides = {}) => ({
  uid,
  name: 'Member Satu',
  fullName: 'Member Satu',
  email,
  phoneNumber: '08123456789',
  phone: '08123456789',
  role: 'customer',
  createdAt: serverTimestamp(),
  ...overrides,
});

const validOrder = (customerId, overrides = {}) => ({
  customerId,
  customerName: 'Member Satu',
  items: [
    {
      productId: 'p1',
      productName: 'Es Kopi Susu',
      quantity: 1,
      size: 'Medium',
      unitPrice: 18000,
      subtotal: 18000,
    },
  ],
  totalPrice: 18000,
  paymentMethod: 'QRIS Barista Mock',
  paymentStatus: 'simulated',
  status: 'Diterima',
  orderType: 'Pickup',
  useEcoPackaging: false,
  orderNote: '',
  createdAt: serverTimestamp(),
  ...overrides,
});

describe('users', () => {
  it('member boleh membuat profil sendiri dengan payload valid', async () => {
    await assertSucceeds(
      setDoc(doc(memberDb(), 'users', MEMBER.uid), validUserDoc(MEMBER.uid, MEMBER.email)),
    );
  });

  it('member TIDAK boleh membuat profil dengan role admin (privilege escalation)', async () => {
    await assertFails(
      setDoc(
        doc(memberDb(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, MEMBER.email, { role: 'admin' }),
      ),
    );
  });

  it('member TIDAK boleh membuat profil untuk uid lain', async () => {
    await assertFails(
      setDoc(doc(memberDb(), 'users', OTHER.uid), validUserDoc(OTHER.uid, OTHER.email)),
    );
  });

  it('member TIDAK boleh membuat profil dengan email berbeda dari token', async () => {
    await assertFails(
      setDoc(
        doc(memberDb(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, 'palsu@karasko.test'),
      ),
    );
  });

  it('anonymous TIDAK boleh membuat profil', async () => {
    await assertFails(
      setDoc(doc(anonDb(), 'users', MEMBER.uid), validUserDoc(MEMBER.uid, MEMBER.email)),
    );
  });

  it('member boleh mengubah nama sendiri', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertSucceeds(updateDoc(ref, { name: 'Nama Baru', fullName: 'Nama Baru' }));
  });

  it('member TIDAK boleh menaikkan role dirinya sendiri', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { role: 'admin' }));
  });

  it('member TIDAK boleh membaca profil member lain', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, MEMBER.email),
      );
    });
    await assertFails(getDoc(doc(otherDb(), 'users', MEMBER.uid)));
  });

  // ----------------------------------------------------------------
  // M-1: hasOnly() pada update users
  // ----------------------------------------------------------------
  it('member TIDAK boleh menyisipkan field isAdmin: true saat update profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { name: 'Nama Baru', isAdmin: true }));
  });

  it('member TIDAK boleh menyisipkan field verified: true saat update profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { name: 'Nama Baru', verified: true }));
  });

  it('member TIDAK boleh menyisipkan field permissions saat update profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(
      updateDoc(ref, { name: 'Nama Baru', permissions: ['admin'] }),
    );
  });

  it('member TIDAK boleh menyisipkan isAdmin, verified, dan permissions sekaligus', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(
      updateDoc(ref, {
        name: 'Nama Baru',
        isAdmin: true,
        verified: true,
        permissions: ['admin', 'write:products'],
      }),
    );
  });

  it('member TIDAK boleh menyisipkan field tambahan arbitrer lain saat update profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { name: 'Nama Baru', discountRate: 100 }));
  });

  it('member TIDAK boleh mengubah uid profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { uid: OTHER.uid }));
  });

  it('member TIDAK boleh mengubah email profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { email: 'baru@karasko.test' }));
  });

  it('member TIDAK boleh mengubah createdAt profil', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertFails(updateDoc(ref, { createdAt: new Date(0) }));
  });

  it('member A TIDAK boleh mengubah profil member B', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'users', OTHER.uid),
        validUserDoc(OTHER.uid, OTHER.email),
      );
    });
    await assertFails(
      updateDoc(doc(memberDb(), 'users', OTHER.uid), { name: 'Dibajak' }),
    );
  });

  it('profil user tidak boleh dihapus oleh pemiliknya', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    const { deleteDoc } = require('firebase/firestore');
    await assertFails(deleteDoc(ref));
  });

  it('profil user tidak boleh dihapus oleh admin', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, MEMBER.email),
      );
    });
    const { deleteDoc } = require('firebase/firestore');
    await assertFails(deleteDoc(doc(adminDb(), 'users', MEMBER.uid)));
  });

  // ----------------------------------------------------------------
  // M-3: read dokumen users hanya untuk owner
  // ----------------------------------------------------------------
  it('anonymous TIDAK boleh membaca profil member', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, MEMBER.email),
      );
    });
    await assertFails(getDoc(doc(anonDb(), 'users', MEMBER.uid)));
  });

  it('member boleh membaca profilnya sendiri', async () => {
    const ref = doc(memberDb(), 'users', MEMBER.uid);
    await assertSucceeds(setDoc(ref, validUserDoc(MEMBER.uid, MEMBER.email)));
    await assertSucceeds(getDoc(ref));
  });

  it('admin TIDAK boleh membaca profil member lain (read hanya owner)', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(
        doc(ctx.firestore(), 'users', MEMBER.uid),
        validUserDoc(MEMBER.uid, MEMBER.email),
      );
    });
    await assertFails(getDoc(doc(adminDb(), 'users', MEMBER.uid)));
  });

  it('admin tetap boleh membaca profilnya sendiri', async () => {
    await assertSucceeds(getDoc(doc(adminDb(), 'users', ADMIN.uid)));
  });
});

describe('products', () => {
  it('member boleh membaca produk', async () => {
    await assertSucceeds(getDocs(collection(memberDb(), 'products')));
  });

  it('anonymous TIDAK boleh membaca produk', async () => {
    await assertFails(getDocs(collection(anonDb(), 'products')));
  });

  it('admin lewat custom claim admin:true tetap berjalan tanpa dokumen users', async () => {
    const claimAdminDb = testEnv
      .authenticatedContext('claim-admin', { email: 'claim@karasko.test', admin: true })
      .firestore();
    await assertSucceeds(getDocs(collection(claimAdminDb, 'products')));
    await assertSucceeds(
      setDoc(doc(claimAdminDb, 'products', 'p4'), {
        name: 'Cold Brew',
        basePrice: 22000,
        isAvailable: true,
      }),
    );
  });

  it('admin (role di users/{uid}) boleh CRUD produk tanpa custom claim', async () => {
    await assertSucceeds(
      setDoc(doc(adminDb(), 'products', 'p2'), {
        name: 'Americano',
        basePrice: 15000,
        isAvailable: true,
        category: 'Coffee',
      }),
    );
    await assertSucceeds(updateDoc(doc(adminDb(), 'products', 'p2'), { basePrice: 16000 }));
    await assertSucceeds(getDoc(doc(adminDb(), 'products', 'p2')));
  });

  it('member TIDAK boleh membuat produk', async () => {
    await assertFails(
      setDoc(doc(memberDb(), 'products', 'p3'), {
        name: 'Matcha',
        basePrice: 20000,
        isAvailable: true,
      }),
    );
  });
});

describe('orders', () => {
  it('member boleh membuat pesanan valid untuk dirinya sendiri', async () => {
    await assertSucceeds(
      setDoc(doc(memberDb(), 'orders', 'o1'), validOrder(MEMBER.uid)),
    );
  });

  it('member TIDAK boleh membuat pesanan atas nama user lain', async () => {
    await assertFails(
      setDoc(doc(memberDb(), 'orders', 'o2'), validOrder(OTHER.uid)),
    );
  });

  it('member TIDAK boleh membuat pesanan dengan status awal bukan Diterima', async () => {
    await assertFails(
      setDoc(doc(memberDb(), 'orders', 'o3'), validOrder(MEMBER.uid, { status: 'Selesai' })),
    );
  });

  it('member TIDAK boleh membuat pesanan dengan totalPrice 0', async () => {
    await assertFails(
      setDoc(doc(memberDb(), 'orders', 'o4'), validOrder(MEMBER.uid, { totalPrice: 0 })),
    );
  });

  it('member hanya membaca pesanannya sendiri', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o5'), validOrder(MEMBER.uid));
    });
    await assertSucceeds(getDoc(doc(memberDb(), 'orders', 'o5')));
    await assertFails(getDoc(doc(otherDb(), 'orders', 'o5')));
  });

  it('member tidak bisa melihat daftar pesanan orang lain lewat query', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o6'), validOrder(MEMBER.uid));
    });
    await assertFails(
      getDocs(query(collection(otherDb(), 'orders'), where('customerId', '==', MEMBER.uid))),
    );
  });

  it('admin boleh membaca semua pesanan', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o7'), validOrder(MEMBER.uid));
    });
    await assertSucceeds(getDocs(collection(adminDb(), 'orders')));
  });

  it('admin boleh transisi status Diterima -> Disiapkan', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o8'), validOrder(MEMBER.uid));
    });
    await assertSucceeds(
      updateDoc(doc(adminDb(), 'orders', 'o8'), {
        status: 'Disiapkan',
        updatedAt: serverTimestamp(),
      }),
    );
  });

  it('admin TIDAK boleh transisi status melompati alur (Diterima -> Selesai)', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o9'), validOrder(MEMBER.uid));
    });
    await assertFails(
      updateDoc(doc(adminDb(), 'orders', 'o9'), {
        status: 'Selesai',
        updatedAt: serverTimestamp(),
      }),
    );
  });

  it('member TIDAK boleh mengubah status pesanan', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o10'), validOrder(MEMBER.uid));
    });
    await assertFails(
      updateDoc(doc(memberDb(), 'orders', 'o10'), {
        status: 'Selesai',
        updatedAt: serverTimestamp(),
      }),
    );
  });

  it('pesanan tidak boleh dihapus siapa pun', async () => {
    await testEnv.withSecurityRulesDisabled(async (ctx) => {
      await setDoc(doc(ctx.firestore(), 'orders', 'o11'), validOrder(MEMBER.uid));
    });
    const { deleteDoc } = require('firebase/firestore');
    await assertFails(deleteDoc(doc(adminDb(), 'orders', 'o11')));
  });
});
