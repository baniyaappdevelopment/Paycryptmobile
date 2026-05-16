# PayCrypt Mobile App Suite

Production-ready starter for:
- Flutter customer app (`apps/mobile`)
- Next.js admin panel (`apps/admin`)
- Node.js realtime API (`services/api`)
- Supabase schema (`supabase/sql/schema.sql`)

## Core Flow
1. Customer signs up/logs in with email + password.
2. Customer submits a SELL request with USDT amount + bank/UPI details.
3. API creates request with `pending_txn` and queue ETA = 30 minutes.
4. Admin sees incoming requests in realtime and verifies Trust Wallet transaction hash.
5. Request moves through tabs: Pending -> Verified/Queued -> Paid or Failed.
6. Customer dashboard updates in realtime with queue position and status.

## Security Notes
- Keep service role keys only in backend.
- Verify blockchain transfers via webhook/indexer before marking `verified`.
- Use JWT auth and role checks on admin routes.

## Run
- API: `cd services/api && npm run dev`
- Admin: `cd apps/admin && npm run dev`
- Mobile: `cd apps/mobile && flutter run`
