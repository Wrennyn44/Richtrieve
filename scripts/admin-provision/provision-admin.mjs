import { createInterface } from 'node:readline/promises';
import { stdin, stdout } from 'node:process';
import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { getAuth } from 'firebase-admin/auth';

const projectId = process.env.FIREBASE_PROJECT_ID || 'richtrieve';
const email = process.env.ADMIN_EMAIL?.trim();
const username = process.env.ADMIN_USERNAME?.trim();

if (!email || !username) {
  throw new Error('Set ADMIN_EMAIL and ADMIN_USERNAME before running this script.');
}

const app = initializeApp({
  credential: applicationDefault(),
  projectId,
});
const auth = getAuth(app);
const firestore = getFirestore(app);
const terminal = createInterface({ input: stdin, output: stdout });

try {
  stdout.write(`Firebase project: ${projectId}\nAdmin email: ${email}\nUsername: ${username}\n`);
  const confirmation = await terminal.question('Type "yes" to grant this account administrator access: ');
  if (confirmation !== 'yes') {
    throw new Error('Provisioning cancelled.');
  }
  terminal.close();

  const existingUsername = await firestore
    .collection('users')
    .where('usernameLower', '==', username.toLowerCase())
    .limit(1)
    .get();

  let user = null;
  try {
    user = await auth.getUserByEmail(email);
  } catch (error) {
    if (error.code !== 'auth/user-not-found') throw error;
  }

  const usernameDirectoryRef = firestore
    .collection('username_directory')
    .doc(username.toLowerCase());
  const usernameDirectory = await usernameDirectoryRef.get();
  if (
    usernameDirectory.exists &&
    usernameDirectory.data()?.uid !== user?.uid
  ) {
    throw new Error(`The username "${username}" is already assigned to another account.`);
  }

  const conflictingUsername = existingUsername.docs.find(
    (document) => document.id !== user?.uid,
  );
  if (conflictingUsername) {
    throw new Error(`The username "${username}" is already assigned to another account.`);
  }

  if (user === null) {
    const password = await promptHidden('New account password (input hidden): ');
    if (password.length < 6) {
      throw new Error('Firebase requires a password with at least 6 characters.');
    }
    user = await auth.createUser({
      email,
      password,
      displayName: username,
    });
  }

  const userDocument = firestore.collection('users').doc(user.uid);
  const existingUserDocument = await userDocument.get();
  await firestore.collection('users').doc(user.uid).set(
    {
      id: user.uid,
      name: username,
      email: user.email ?? email,
      username,
      usernameLower: username.toLowerCase(),
      role: 'Administrator',
      updatedAt: FieldValue.serverTimestamp(),
      ...(!existingUserDocument.exists
        ? {
            itemsReportedCount: 0,
            itemsFoundCount: 0,
            createdAt: FieldValue.serverTimestamp(),
          }
        : {}),
    },
    { merge: true },
  );
  await usernameDirectoryRef.set(
    { uid: user.uid, email: user.email ?? email },
    { merge: true },
  );

  await auth.setCustomUserClaims(user.uid, {
    ...user.customClaims,
    admin: true,
    role: 'administrator',
  });

  stdout.write(`Admin access granted to ${email}. Sign out and sign back in to refresh the ID token.\n`);
} finally {
  terminal.close();
}

function promptHidden(prompt) {
  if (!stdin.isTTY || typeof stdin.setRawMode !== 'function') {
    return Promise.reject(new Error('Run this script from an interactive terminal to enter the password securely.'));
  }

  return new Promise((resolve, reject) => {
    let password = '';
    const onData = (key) => {
      if (key === '\u0003') {
        finish(new Error('Password entry cancelled.'));
      } else if (key === '\r' || key === '\n') {
        stdout.write('\n');
        finish(null, password);
      } else if (key === '\u007f' || key === '\b') {
        if (password.length > 0) {
          password = password.slice(0, -1);
          stdout.write('\b \b');
        }
      } else {
        password += key;
        stdout.write('*');
      }
    };

    const finish = (error, value) => {
      stdin.removeListener('data', onData);
      stdin.setRawMode(false);
      stdin.pause();
      if (error) reject(error);
      else resolve(value);
    };

    stdout.write(prompt);
    stdin.setEncoding('utf8');
    stdin.setRawMode(true);
    stdin.resume();
    stdin.on('data', onData);
  });
}
