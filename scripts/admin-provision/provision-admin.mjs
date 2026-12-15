import { createInterface } from 'node:readline/promises';
import { stdin, stdout } from 'node:process';

import { supabaseAdminRequest } from './supabase-admin.mjs';

const email = process.env.ADMIN_EMAIL?.trim();
const username = process.env.ADMIN_USERNAME?.trim();
if (!email || !username) {
  throw new Error('Set ADMIN_EMAIL and ADMIN_USERNAME before running this script.');
}

const terminal = createInterface({ input: stdin, output: stdout });
try {
  stdout.write(`Supabase URL: ${process.env.SUPABASE_URL}\nAdmin email: ${email}\nUsername: ${username}\n`);
  const confirmation = await terminal.question(
    'Type "yes" to create this administrator account: ',
  );
  if (confirmation !== 'yes') throw new Error('Provisioning cancelled.');
  terminal.close();

  const password = await promptHidden('New account password (input hidden): ');
  if (password.length < 8) {
    throw new Error('Use a password with at least 8 characters.');
  }
  const user = await supabaseAdminRequest('/auth/v1/admin/users', {
    method: 'POST',
    body: {
      email,
      password,
      email_confirm: true,
      user_metadata: { name: username, username },
    },
  });
  if (typeof user?.id !== 'string') {
    throw new Error('Supabase did not return the new user ID.');
  }

  const profiles = await supabaseAdminRequest(
    `/rest/v1/profiles?id=eq.${encodeURIComponent(user.id)}`,
    {
      method: 'PATCH',
      body: {
        name: username,
        email,
        username,
        role: 'administrator',
        updated_at: new Date().toISOString(),
      },
    },
  );
  if (!Array.isArray(profiles) || profiles.length !== 1) {
    throw new Error(
      'The Auth user was created, but its Supabase profile could not be updated.',
    );
  }
  stdout.write(`Administrator account created for ${email}.\n`);
} finally {
  terminal.close();
}

function promptHidden(prompt) {
  if (!stdin.isTTY || typeof stdin.setRawMode !== 'function') {
    return Promise.reject(
      new Error('Run this script from an interactive terminal to enter the password securely.'),
    );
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
