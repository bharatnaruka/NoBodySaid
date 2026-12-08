# Nobody Said — setup guide

A daily rare-answer trivia game. Static page (`index.html`) + Supabase (players, answers, scores, unlocks) + one Vercel function (`api/stripe-webhook.js`) that turns on unlimited after a Stripe payment.

Players don't need an account: each browser gets an anonymous Supabase sign-in. Someone who paid can restore unlimited on another device by signing in with the email they used at checkout.

## 1. Supabase (database) — about 10 minutes
1. Create a free project at supabase.com.
2. **SQL Editor** → paste all of `supabase/schema.sql` → **Run**.
3. **Authentication → Sign In / Providers**: turn on **Allow anonymous sign-ins**. Keep Email enabled (used for "restore purchase").
4. **Authentication → URL Configuration**: Site URL `https://nobodysaid.io`; add `https://nobodysaid.io/**` to Redirect URLs.
5. **Project Settings → API**: copy the **Project URL** and the **anon public** key into the `CFG` block near the top of the script in `index.html`. Also note the **service_role** key for step 3 (keep it secret — never put it in `index.html`).

## 2. GitHub
Create a new repository and upload this whole folder (keep the `api/` and `supabase/` folders).

## 3. Vercel (hosting) — about 5 minutes
1. At vercel.com, **Add New → Project**, import the repository. Framework preset: **Other**. Deploy.
2. **Settings → Environment Variables**, add:
   | Name | Where to find it |
   |---|---|
   | `SUPABASE_URL` | Supabase Project URL |
   | `SUPABASE_SERVICE_ROLE_KEY` | Supabase service_role key |
   | `STRIPE_SECRET_KEY` | Stripe → Developers → API keys (`sk_live_...`) |
   | `STRIPE_WEBHOOK_SECRET` | from step 4 below (`whsec_...`) |
   | `STRIPE_PAYMENT_LINK_ID` | optional: your Payment Link's id (`plink_...`) |
3. Redeploy after adding them.

## 4. Domain: nobodysaid.io
1. Vercel → your project → **Settings → Domains** → add `nobodysaid.io` (and `www.nobodysaid.io`).
2. At your registrar, add the DNS records Vercel shows you (usually an A record for the root and a CNAME for www). It can take from minutes to a few hours.

## 5. Stripe
1. **Developers → Webhooks → Add endpoint**: URL `https://nobodysaid.io/api/stripe-webhook`; events `checkout.session.completed` and `checkout.session.async_payment_succeeded`. Copy the **signing secret** into `STRIPE_WEBHOOK_SECRET` on Vercel, then redeploy.
2. Your Payment Link → **After payment** → **Don't show confirmation page** → redirect to `https://nobodysaid.io/?paid=1`. The game then confirms the unlock by itself.
3. Test first in Stripe **test mode** (test Payment Link + test keys + test webhook), with card `4242 4242 4242 4242`.

## Changing things later
- Prompts and answers: the `P` list near the top of the script in `index.html`. Each answer is `name/alias=starter count`; `=0` makes a valid answer nobody has given yet.
- Price text: `PRICE` in `CFG` (the real price is set in Stripe).
