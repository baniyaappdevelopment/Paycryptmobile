# Vercel Deploy Guide (Separate Frontend + Backend)

1. Deploy Supabase SQL from `supabase/sql/schema.sql`.
2. Create Vercel project `paycrypt-api` with root directory `services/api`.
3. Add backend env vars in `paycrypt-api`:
   - `SUPABASE_URL`
   - `SUPABASE_SERVICE_ROLE`
   - `ADMIN_TOKEN`
   - `TRUST_WALLET_ADDRESS`
   - `TRUST_WALLET_SEND_LINK`
   - `CHAINSCAN_API_URL`
   - `CHAINSCAN_API_KEY`
   - `CHAINSCAN_NETWORK`
   - `CHAIN_TOKEN_SYMBOL`
   - `TRONSCAN_API_URL`
   - `TRON_USDT_CONTRACT`
4. Deploy and copy API domain, for example `https://paycrypt-api.vercel.app`.
5. Create second Vercel project `paycrypt-admin` with root directory `apps/admin`.
6. Add admin env vars in `paycrypt-admin`:
   - `NEXT_PUBLIC_API_URL=https://paycrypt-api.vercel.app`
   - `ADMIN_API_TOKEN=<same ADMIN_TOKEN used in API>`
7. Deploy admin and open app domain.
8. Build Flutter with production dart-defines:
   - `--dart-define=SUPABASE_URL=...`
   - `--dart-define=SUPABASE_ANON_KEY=...`
   - `--dart-define=API_BASE_URL=https://paycrypt-api.vercel.app`
   - `--dart-define=TRUST_WALLET_RECEIVE_ADDRESS=...`
   - `--dart-define=TRUST_WALLET_SEND_LINK=...`

## Notes

- Backend is configured for Vercel serverless using `services/api/api/index.ts` and `services/api/vercel.json`.
- Socket.io is available in local server mode, but Vercel serverless should rely on polling/Supabase realtime for live updates.
- Queue logic enforces minimum 30 minutes using `queue_release_at`.
- Security: keep API keys in Vercel environment variables only, never in source code.
- TRON wallets (`T...`) are verified through TRON transaction details endpoint and TRC20 transfer matching.
