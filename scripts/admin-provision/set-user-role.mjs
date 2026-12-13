import { createInterface } from 'node:readline/promises';
import { stdin, stdout } from 'node:process';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getAuth } from 'firebase-admin/auth';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';

const projectId = process.env.FIREBASE_PROJECT_ID || 'richtrieve';
const uid = process.env.TARGET_USER_UID?.trim();
const role = process.env.TARGET_USER_ROLE?.trim().toLowerCase();
const labels = {
  student: 'Student',
  teacher: 'Teacher',
  administrator: 'Administrator',
};

if (!uid || !Object.hasOwn(labels, role)) {
  throw new Error(
    'Set TARGET_USER_UID and TARGET_USER_ROLE (student, teacher, or administrator).',
  );
}

const app = initializeApp({
  credential: applicationDefault(),
  projectId,
});
const auth = getAuth(app);
const firestore = getFirestore(app);
const terminal = createInterface({ input: stdin, output: stdout });

try {
  const user = await auth.getUser(uid);
  stdout.write(
    `Firebase project: ${projectId}\nAccount: ${user.email ?? uid}\nNew role: ${labels[role]}\n`,
  );
  const confirmation = await terminal.question('Type "yes" to apply this role: ');
  if (confirmation !== 'yes') throw new Error('Role change cancelled.');

  const claims = { ...user.customClaims, role };
  if (role === 'administrator') {
    claims.admin = true;
  } else {
    delete claims.admin;
  }
  await auth.setCustomUserClaims(uid, claims);
  await firestore.collection('users').doc(uid).set(
    {
      id: uid,
      name: user.displayName || user.email?.split('@')[0] || 'Campus member',
      email: user.email ?? '',
      role: labels[role],
      itemsReportedCount: 0,
      itemsFoundCount: 0,
      updatedAt: FieldValue.serverTimestamp(),
    },
    { merge: true },
  );
  stdout.write('Role updated. The account must sign out and back in to refresh its ID token.\n');
} finally {
  terminal.close();
}
