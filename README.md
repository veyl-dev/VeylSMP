# VeylSMP Website

Premium Minecraft network storefront and management system built with Next.js 15, React 19, Tailwind CSS 4, and Supabase.

## Local setup
1. Use Node.js 20.9+.
2. Copy `.env.example` to `.env.local`.
3. Set `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`, and the server host/port.
4. Run `npm install`, then `npm run dev`.
5. Apply Supabase migrations in order: `0001_initial.sql` through `0007_suspicious_review_guard.sql`.
6. Enable Google and Discord providers in Supabase Auth; add `https://YOUR_DOMAIN/auth/callback` as the callback URL.
7. Deploy to Vercel and add the same environment variables there.

## First administrator
Create your own account, then run the commented bootstrap SQL at the bottom of `0001_initial.sql` with your exact account email. Never expose the service-role key or grant admin based on user-editable metadata.

## Environment variables
- `NEXT_PUBLIC_SUPABASE_URL`, `NEXT_PUBLIC_SUPABASE_ANON_KEY`: public Supabase client.
- `SUPABASE_SERVICE_ROLE_KEY`: server-only secret, never prefix with NEXT_PUBLIC.
- `MINECRAFT_SERVER_HOST`, `MINECRAFT_SERVER_PORT`: fallback server address; the editable `server` site setting takes precedence.
- `NEXT_PUBLIC_DISCORD_URL`: public Discord invite.
- `RANK_DELIVERY_WEBHOOK_URL`, `RANK_DELIVERY_WEBHOOK_SECRET`: server-only authenticated Minecraft command relay.

## Admin features
Visit `/admin` after your account has been promoted to admin. Use `/admin/content` to manage ranks, game modes, announcements, GCash/Maya account details, and public/server site settings. The CMS supports image uploads to the public `site-assets` bucket. Receipt uploads are stored separately in the private `payment-receipts` bucket.

## Payment and rank fulfillment
Customers sign in, choose an active rank, select an enabled GCash/Maya method, submit their Minecraft username, transaction reference, and receipt. The server re-reads the rank price, validates file type/size, checks duplicate references and receipt hashes, and stores the receipt privately. Admins review signed receipt links and approve/reject through the database RPC. Only approval creates a purchase and queued rank-delivery record.

The authenticated `POST /api/internal/deliveries/process` endpoint processes queued deliveries. Configure a trusted command relay that accepts the configured bearer secret and honors the purchase ID as an idempotency key. If no relay URL is configured, the delivery is marked `manual` for staff fulfillment. Do not expose relay credentials to the browser.

## Implemented in this repository
- Responsive blue/black storefront, dynamic database-backed rank cards, basket and product detail modal.
- CMS-driven hero copy/image, server address, game modes, announcements, payment methods and uploaded public assets.
- Live Java server status endpoint with honest unavailable/offline states.
- Google and Discord OAuth login structure, customer account and payment history.
- Admin-only dashboard, content editor, payment review queue, audit logs and protected APIs.
- PostgreSQL schema, role checks, RLS, private receipt storage, duplicate reference/hash checks and atomic payment approval.
- Rank delivery queue and authenticated server-side relay processor.

## Still required before accepting real payments
- Add your own Supabase project credentials and configure OAuth providers.
- Configure your actual GCash and Maya details in `/admin/content`; enable only the methods you accept.
- Test the complete OAuth, payment, receipt review, rejection, approval and delivery flows in a staging environment.
- Configure and test a Minecraft command relay; ensure it validates usernames and is idempotent.
- Add production rate limiting/abuse monitoring, user suspension tooling, notification inbox, retry/recovery operations and full end-to-end automated tests.
- Review Supabase Storage policies and database migrations in your own project before launch.

The repository is a working foundation, not a claim that production secrets, payment accounts, or Minecraft delivery infrastructure have already been configured.
