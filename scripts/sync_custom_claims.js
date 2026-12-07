#!/usr/bin/env node

/**
 * Sinkronisasi Firebase Authentication custom claims untuk integrasi
 * Supabase Third-Party Auth.
 *
 * Hanya akun dengan role Firestore valid (admin/customer) yang mendapat
 * karasko_role. Akun dengan profil hilang, role tidak valid, atau error
 * baca Firestore akan dilewati (tidak diberi karasko_role).
 */

const admin = require('firebase-admin');

function parseArgs(argv) {
  const args = { dryRun: false, project: null };
  for (let i = 0; i < argv.length; i++) {
    const arg = argv[i];
    if (arg === '--dry-run') {
      args.dryRun = true;
    } else if (arg === '--project') {
      args.project = argv[++i];
    }
  }
  return args;
}

function validRole(role) {
  return role === 'admin' || role === 'customer';
}

async function main() {
  const args = parseArgs(process.argv.slice(2));

  if (!process.env.GOOGLE_APPLICATION_CREDENTIALS) {
    console.error(
      'ERROR: GOOGLE_APPLICATION_CREDENTIALS belum diatur. ' +
        'Arahkan ke file service account Firebase Admin SDK.',
    );
    process.exit(1);
  }

  const initOptions = {};
  if (args.project) initOptions.projectId = args.project;
  admin.initializeApp(initOptions);

  const auth = admin.auth();
  const db = admin.firestore();

  const summary = {
    processed: 0,
    readSuccess: 0,
    updated: 0,
    skippedInvalidRole: 0,
    skippedError: 0,
    skippedUnchanged: 0,
  };

  let nextPageToken;
  const pageSize = 1000;

  do {
    const result = await auth.listUsers(pageSize, nextPageToken);
    nextPageToken = result.pageToken;

    for (const user of result.users) {
      summary.processed++;
      const uid = user.uid;

      let firestoreRole = null;
      let profileFound = false;
      let readError = false;

      try {
        const snap = await db.collection('users').doc(uid).get();
        if (snap.exists) {
          profileFound = true;
          firestoreRole = snap.data()?.role ?? null;
          summary.readSuccess++;
        }
      } catch (err) {
        readError = true;
        console.warn(`[${uid}] SKIP (error baca Firestore): ${err.message}`);
        summary.skippedError++;
        continue;
      }

      if (readError) {
        continue;
      }

      // Profil tidak ditemukan atau role tidak valid: SKIP.
      if (!profileFound || !validRole(firestoreRole)) {
        const reason = !profileFound
          ? 'profil tidak ditemukan'
          : `role tidak valid (${firestoreRole})`;
        console.log(`[${uid}] SKIP (${reason})`);
        summary.skippedInvalidRole++;
        continue;
      }

      const existingClaims = user.customClaims || {};
      const newClaims = { ...existingClaims };
      newClaims.role = 'authenticated';
      newClaims.karasko_role = firestoreRole;

      const changed =
        existingClaims.role !== newClaims.role ||
        existingClaims.karasko_role !== newClaims.karasko_role;

      if (!changed) {
        summary.skippedUnchanged++;
        continue;
      }

      if (args.dryRun) {
        console.log(
          `[DRY-RUN] ${uid} (${user.email || '-'}) ` +
            `role=${existingClaims.role || '<none>'} -> authenticated, ` +
            `karasko_role=${existingClaims.karasko_role || '<none>'} -> ${firestoreRole}`,
        );
      } else {
        await auth.setCustomUserClaims(uid, newClaims);
        console.log(
          `[UPDATED] ${uid} (${user.email || '-'}) ` +
            `role=authenticated, karasko_role=${firestoreRole}`,
        );
      }
      summary.updated++;
    }
  } while (nextPageToken);

  console.log('');
  console.log('Ringkasan:');
  console.log(`  diproses                : ${summary.processed}`);
  console.log(`  profil berhasil dibaca  : ${summary.readSuccess}`);
  console.log(`  ${args.dryRun ? 'akan diperbarui' : 'diperbarui'}        : ${summary.updated}`);
  console.log(`  dilewati (role invalid) : ${summary.skippedInvalidRole}`);
  console.log(`  dilewati (error)        : ${summary.skippedError}`);
  console.log(`  dilewati (tidak berubah): ${summary.skippedUnchanged}`);
  if (args.dryRun) {
    console.log('');
    console.log('Dry-run selesai. Tidak ada perubahan yang ditulis.');
  }
}

main().catch((err) => {
  console.error('Fatal error:', err);
  process.exit(1);
});
