import { createInterface } from 'node:readline/promises';
import { stdin, stdout } from 'node:process';

import { supabaseAdminRequest } from './supabase-admin.mjs';

const userId = process.env.TARGET_USER_UID?.trim();
const role = process.env.TARGET_USER_ROLE?.trim().toLowerCase();
const labels = {
  student: 'Student',
  teacher: 'Teacher',
  administrator: 'Administrator',
};

if (!userId || !Object.hasOwn(labels, role)) {
  throw new Error(
    'Set TARGET_USER_UID and TARGET_USER_ROLE (student, teacher, or administrator).',
  );
}

const terminal = createInterface({ input: stdin, output: stdout });
try {
  stdout.write(`User ID: ${userId}\nNew role: ${labels[role]}\n`);
  const confirmation = await terminal.question('Type "yes" to apply this role: ');
  if (confirmation !== 'yes') throw new Error('Role change cancelled.');

  const profiles = await supabaseAdminRequest(
    `/rest/v1/profiles?id=eq.${encodeURIComponent(userId)}`,
    {
      method: 'PATCH',
      body: { role, updated_at: new Date().toISOString() },
    },
  );
  if (!Array.isArray(profiles) || profiles.length !== 1) {
    throw new Error('No matching Supabase profile was updated.');
  }
  stdout.write(
    'Role updated. The account should sign out and back in to refresh its session.\n',
  );
} finally {
  terminal.close();
}
