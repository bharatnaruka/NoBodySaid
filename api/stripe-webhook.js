// Vercel serverless function: Stripe calls this after a successful checkout,
// and it records the unlimited unlock in Supabase.
import Stripe from "stripe";
import { createClient } from "@supabase/supabase-js";

const stripe = new Stripe(process.env.STRIPE_SECRET_KEY);
const sb = createClient(process.env.SUPABASE_URL, process.env.SUPABASE_SERVICE_ROLE_KEY, {
  auth: { persistSession: false },
});

export async function POST(request) {
  const body = await request.text();
  const sig = request.headers.get("stripe-signature");

  let event;
  try {
    event = await stripe.webhooks.constructEventAsync(body, sig, process.env.STRIPE_WEBHOOK_SECRET);
  } catch {
    return new Response("Bad signature", { status: 400 });
  }

  if (event.type === "checkout.session.completed" || event.type === "checkout.session.async_payment_succeeded") {
    const s = event.data.object;
    if (s.payment_status !== "paid") return new Response("Not paid yet");

    // Optional: only count purchases from the unlimited Payment Link (plink_...).
    const linkId = process.env.STRIPE_PAYMENT_LINK_ID;
    if (linkId && s.payment_link !== linkId) return new Response("Ignored");

    const row = {
      stripe_session: s.id,
      email: s.customer_details?.email?.toLowerCase() || null,
    };
    const uid = s.client_reference_id;
    if (uid && /^[0-9a-f-]{36}$/i.test(uid)) row.user_id = uid;

    const { error } = await sb.from("members").upsert(row, { onConflict: "stripe_session" });
    if (error) return new Response("Database error", { status: 500 }); // Stripe will retry
  }

  return new Response("ok");
}
