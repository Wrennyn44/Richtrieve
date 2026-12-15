const supabaseUrl = process.env.SUPABASE_URL?.trim().replace(/\/+$/, '');
const serviceRoleKey = process.env.SUPABASE_SERVICE_ROLE_KEY?.trim();

if (!supabaseUrl || !serviceRoleKey) {
  throw new Error(
    'Set SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY in your local PowerShell session.',
  );
}

const parsedUrl = new URL(supabaseUrl);
if (parsedUrl.protocol !== 'https:' && parsedUrl.hostname !== 'localhost') {
  throw new Error('SUPABASE_URL must use HTTPS except for localhost.');
}

export async function supabaseAdminRequest(path, { method = 'GET', body } = {}) {
  const response = await fetch(`${supabaseUrl}${path}`, {
    method,
    headers: {
      apikey: serviceRoleKey,
      Authorization: `Bearer ${serviceRoleKey}`,
      'Content-Type': 'application/json',
      Prefer: 'return=representation',
    },
    ...(body === undefined ? {} : { body: JSON.stringify(body) }),
  });
  const responseText = await response.text();
  if (!response.ok) {
    throw new Error(
      `Supabase Admin API request failed (${response.status}): ${responseText || response.statusText}`,
    );
  }
  if (!responseText) return null;
  return JSON.parse(responseText);
}
