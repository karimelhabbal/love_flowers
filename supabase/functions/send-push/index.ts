import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL') ?? '';
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY') ?? '';
const FCM_SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: { persistSession: false, autoRefreshToken: false },
});

type ServiceAccount = {
  project_id: string;
  client_email: string;
  private_key: string;
  token_uri: string;
};

type NotificationRow = {
  id: string;
  customer_id: string;
  title_ar?: string | null;
  title_en?: string | null;
  body_ar?: string | null;
  body_en?: string | null;
  order_id?: string | null;
};

let cachedToken: { value: string; expiresAt: number } | null = null;

function json(status: number, body: unknown): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json; charset=utf-8' },
  });
}

function base64Url(bytes: Uint8Array): string {
  let binary = '';
  for (const byte of bytes) binary += String.fromCharCode(byte);
  return btoa(binary)
    .replace(/\+/g, '-')
    .replace(/\//g, '_')
    .replace(/=+$/g, '');
}

function decodePem(pem: string): Uint8Array {
  const normalized = pem
    .replace('-----BEGIN PRIVATE KEY-----', '')
    .replace('-----END PRIVATE KEY-----', '')
    .replace(/\s+/g, '');
  const raw = atob(normalized);
  const bytes = new Uint8Array(raw.length);
  for (let i = 0; i < raw.length; i++) bytes[i] = raw.charCodeAt(i);
  return bytes;
}

async function getGoogleAccessToken(sa: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  if (cachedToken && cachedToken.expiresAt - 60 > now) return cachedToken.value;

  const header = base64Url(
    new TextEncoder().encode(JSON.stringify({ alg: 'RS256', typ: 'JWT' })),
  );
  const claims = base64Url(
    new TextEncoder().encode(
      JSON.stringify({
        iss: sa.client_email,
        scope: FCM_SCOPE,
        aud: sa.token_uri,
        iat: now,
        exp: now + 3600,
      }),
    ),
  );
  const unsigned = `${header}.${claims}`;
  const key = await crypto.subtle.importKey(
    'pkcs8',
    decodePem(sa.private_key),
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const signature = await crypto.subtle.sign(
    'RSASSA-PKCS1-v1_5',
    key,
    new TextEncoder().encode(unsigned),
  );
  const assertion = `${unsigned}.${base64Url(new Uint8Array(signature))}`;

  const response = await fetch(sa.token_uri, {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({
      grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer',
      assertion,
    }),
  });
  if (!response.ok) {
    throw new Error(`Google token exchange failed: ${await response.text()}`);
  }
  const data = await response.json();
  cachedToken = {
    value: data.access_token,
    expiresAt: now + (data.expires_in ?? 3600),
  };
  return data.access_token;
}

async function sendToToken(
  sa: ServiceAccount,
  token: string,
  notification: NotificationRow,
): Promise<'sent' | 'invalid' | 'retryable'> {
  const accessToken = await getGoogleAccessToken(sa);
  const title = notification.title_ar || notification.title_en || 'Love Flowers';
  const body = notification.body_ar || notification.body_en || '';
  const message = {
    message: {
      token,
      notification: { title, body },
      data: {
        notification_id: notification.id,
        order_id: notification.order_id ?? '',
        // Manual announcements have no order; the app opens the inbox for
        // those instead of trying to open a non-existent order.
        type: notification.order_id ? 'order_status' : 'announcement',
      },
      android: {
        priority: 'high',
        notification: { default_sound: true, default_vibrate_timings: true },
      },
    },
  };

  for (let attempt = 0; attempt < 3; attempt++) {
    const response = await fetch(
      `https://fcm.googleapis.com/v1/projects/${sa.project_id}/messages:send`,
      {
        method: 'POST',
        headers: {
          Authorization: `Bearer ${accessToken}`,
          'Content-Type': 'application/json; charset=utf-8',
        },
        body: JSON.stringify(message),
      },
    );
    if (response.ok) return 'sent';
    const responseBody = await response.text();
    if (
      response.status === 404 ||
      responseBody.includes('UNREGISTERED') ||
      responseBody.includes('registration-token-not-registered') ||
      (response.status === 400 &&
        (responseBody.includes('INVALID_ARGUMENT') ||
          responseBody.includes('invalid argument')))
    ) {
      return 'invalid';
    }
    if (
      (response.status === 429 || response.status >= 500) &&
      attempt < 2
    ) {
      await new Promise((resolve) =>
        setTimeout(resolve, 250 * Math.pow(2, attempt)),
      );
      continue;
    }
    console.error(`FCM send failed (${response.status}): ${responseBody}`);
    return 'retryable';
  }
  return 'retryable';
}

Deno.serve(async (request) => {
  if (request.method !== 'POST') {
    return json(405, { error: 'Method not allowed' });
  }

  try {
    const providedSecret = request.headers.get('x-webhook-secret') ?? '';
    const { data: expectedSecret } = await supabase.rpc('get_fcm_secret', {
      p_name: 'fcm_webhook_secret',
    });
    if (!expectedSecret || providedSecret !== expectedSecret) {
      return json(401, { error: 'Unauthorized' });
    }

    const payload = await request.json();
    const record: NotificationRow | undefined = payload?.record ?? payload;
    if (!record?.id || !record?.customer_id) {
      return json(400, { error: 'notification record required' });
    }

    const { data: serviceAccountJson, error: secretError } = await supabase.rpc(
      'get_fcm_secret',
      { p_name: 'fcm_service_account' },
    );
    if (secretError || !serviceAccountJson) {
      return json(500, { error: 'FCM service account is not configured' });
    }
    const serviceAccount = JSON.parse(serviceAccountJson) as ServiceAccount;

    const { data: devices, error: devicesError } = await supabase
      .from('device_tokens')
      .select('token')
      .eq('user_id', record.customer_id);
    if (devicesError) throw devicesError;
    if (!devices || devices.length === 0) {
      return json(200, { sent: 0, skipped: 0 });
    }

    let sent = 0;
    let skipped = 0;
    let cleaned = 0;
    let failed = 0;

    for (const device of devices) {
      const token = device.token as string;
      const claim = await supabase
        .from('notification_deliveries')
        .insert({ notification_id: record.id, token });
      if (claim.error) {
        // Duplicate claim means another invocation already delivered it.
        skipped++;
        continue;
      }

      const result = await sendToToken(serviceAccount, token, record);
      if (result === 'sent') {
        sent++;
      } else if (result === 'invalid') {
        cleaned++;
        await supabase.from('device_tokens').delete().eq('token', token);
      } else {
        failed++;
        await supabase
          .from('notification_deliveries')
          .delete()
          .eq('notification_id', record.id)
          .eq('token', token);
      }
    }

    return json(200, { sent, skipped, cleaned, failed });
  } catch (error) {
    console.error('send-push failed', error);
    return json(500, { error: 'push delivery failed' });
  }
});
