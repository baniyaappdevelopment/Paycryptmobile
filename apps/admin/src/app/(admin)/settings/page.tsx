export default function SettingsPage() {
  return (
    <section className="glass rounded-2xl p-6">
      <h1 className="mb-4 text-3xl font-semibold">Settings</h1>
      <p className="text-slate-300">Configure admin credentials through Vercel environment variables:</p>
      <ul className="mt-3 list-disc pl-6 text-sm text-slate-300">
        <li>ADMIN_LOGIN_EMAIL</li>
        <li>ADMIN_LOGIN_PASSWORD</li>
        <li>ADMIN_WEB_TOKEN</li>
        <li>ADMIN_SESSION_SECRET</li>
        <li>ADMIN_API_TOKEN</li>
      </ul>
    </section>
  );
}
