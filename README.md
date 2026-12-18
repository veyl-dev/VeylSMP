# VeylSMP Website

Premium Minecraft network storefront and management system built with Next.js 15, React 19, Tailwind CSS 4, and Supabase.

## Local setup
1. Use Node.js 20.9+.
2. Copy `.env.example` to `.env.local` and fill in Supabase URL and anon/publishable key.
3. Run `npm install`, then `npm run dev`.
4. Apply `supabase/migrations/0001_initial.sql` in Supabase SQL Editor.
5. Enable Google and Discord providers in Supabase Auth; add `https://YOUR_DOMAIN/auth/callback` as the callback URL.
6. Deploy to Vercel and add the environment variables from `.env.example`.

## First administrator
After creating your own account, run the commented bootstrap SQL at the bottom of the migration with your exact account email. Never expose the service-role key or grant admin based on user-editable metadata.

## Important deployment configuration
- `NEXT_PUBLIC_SUPABASE_URL` and `NEXT_PUBLIC_SUPABASE_ANON_KEY`: public Supabase client.
- `SUPABASE_SERVICE_ROLE_KEY`: server-only secret, never prefix with NEXT_PUBLIC.
- `MINECRAFT_SERVER_HOST` and `MINECRAFT_SERVER_PORT`: live status source.
- Google/Discord OAuth credentials are configured in Supabase Auth, not committed to this repository.
- Payment account details should be set privately in the admin-managed `payment_methods` table.
- Rank fulfillment requires a separately secured Minecraft command relay. Do not expose relay credentials in browser code.

## Current implementation
Implemented: premium responsive storefront, database-backed rank catalogue with safe fallback display, basket, product detail modal, live server-status endpoint, Supabase OAuth callback/login, customer account/payment history shell, admin role gate and overview, initial PostgreSQL schema with RLS.

Not yet production-complete: checkout submission/receipt upload, payment review actions and transactional approval, private receipt bucket policies, editable CMS forms, user management, notifications, and authenticated idempotent Minecraft rank-delivery relay. Do not accept real payments until these are implemented and tested end-to-end.
