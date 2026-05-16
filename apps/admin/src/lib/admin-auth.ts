export const ADMIN_SESSION_COOKIE = 'paycrypt_admin_session';

export function getAdminCredentials() {
  return {
    email: process.env.ADMIN_LOGIN_EMAIL ?? 'admin@paycrypt.app',
    password: process.env.ADMIN_LOGIN_PASSWORD ?? 'ChangeThisStrongPassword',
    token: process.env.ADMIN_WEB_TOKEN ?? 'paycrypt-admin-session-token',
  };
}
