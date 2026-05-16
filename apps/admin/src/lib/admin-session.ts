import crypto from 'node:crypto';

import { ADMIN_SESSION_COOKIE, getAdminCredentials } from './admin-auth';

type SessionPayload = {
  email: string;
  exp: number;
};

function getSessionSecret() {
  return process.env.ADMIN_SESSION_SECRET ?? getAdminCredentials().token;
}

function sign(payloadBase64: string) {
  return crypto.createHmac('sha256', getSessionSecret()).update(payloadBase64).digest('hex');
}

export function createAdminSessionCookieValue(email: string) {
  const payload: SessionPayload = {
    email,
    exp: Date.now() + 1000 * 60 * 60 * 12,
  };
  const encoded = Buffer.from(JSON.stringify(payload), 'utf8').toString('base64url');
  const signature = sign(encoded);
  return `${encoded}.${signature}`;
}

export function verifyAdminSessionCookieValue(value?: string | null) {
  if (!value) return false;
  const [encoded, signature] = value.split('.');
  if (!encoded || !signature) return false;
  if (sign(encoded) !== signature) return false;

  try {
    const payload = JSON.parse(Buffer.from(encoded, 'base64url').toString('utf8')) as SessionPayload;
    const creds = getAdminCredentials();
    if (payload.email !== creds.email) return false;
    if (payload.exp < Date.now()) return false;
    return true;
  } catch {
    return false;
  }
}

export function requireAdminSessionFromCookie(headerCookie?: string | null) {
  if (!headerCookie) return false;
  const target = headerCookie
    .split(';')
    .map((v) => v.trim())
    .find((v) => v.startsWith(`${ADMIN_SESSION_COOKIE}=`));
  if (!target) return false;
  const value = target.slice(`${ADMIN_SESSION_COOKIE}=`.length);
  return verifyAdminSessionCookieValue(value);
}
