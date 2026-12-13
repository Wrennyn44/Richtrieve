import { applicationDefault, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';

const projectId = process.env.FIREBASE_PROJECT_ID || 'richtrieve';
const app = initializeApp({
  credential: applicationDefault(),
  projectId,
});
const firestore = getFirestore(app);

const [users, existingDirectory] = await Promise.all([
  firestore.collection('users').get(),
  firestore.collection('username_directory').get(),
]);
const usernames = new Map();
for (const document of users.docs) {
  const data = document.data();
  const username = (
    typeof data.usernameLower === 'string'
      ? data.usernameLower
      : typeof data.username === 'string'
        ? data.username.trim().toLowerCase()
        : ''
  ).trim().toLowerCase();
  const email = typeof data.email === 'string' ? data.email.trim() : '';
  if (!username || !email) continue;

  const previousUid = usernames.get(username);
  if (previousUid && previousUid !== document.id) {
    throw new Error(`Duplicate username found in users: ${username}`);
  }
  usernames.set(username, document.id);
}

const directoryOwnerByName = new Map(
  existingDirectory.docs.map((document) => [
    document.id,
    document.data().uid,
  ]),
);
for (const [username, uid] of usernames) {
  const existingUid = directoryOwnerByName.get(username);
  if (existingUid && existingUid !== uid) {
    throw new Error(`Username directory conflict for: ${username}`);
  }
}

const entries = [...usernames.entries()];
for (let start = 0; start < entries.length; start += 450) {
  const batch = firestore.batch();
  for (const [username, uid] of entries.slice(start, start + 450)) {
    const user = users.docs.find((document) => document.id === uid);
    if (!user) continue;
    batch.set(
      firestore.collection('username_directory').doc(username),
      { uid, email: user.data().email },
      { merge: true },
    );
  }
  await batch.commit();
}

console.log(`Indexed ${entries.length} existing usernames in ${projectId}.`);
