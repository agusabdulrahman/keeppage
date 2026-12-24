// google-token: keeps the user's Google refresh token on the server and hands
// out short-lived Drive access tokens, so the app does not need a new Google
// sign-in every hour or after a reload.
//
// POST { action: "store", refresh_token }  -> { ok: true }
// POST { action: "access_token" }          -> { access_token, expires_in }
//                                             409 { error: "reauth" } when Google
//                                             no longer accepts the refresh token
// POST { action: "revoke" }                -> { ok: true }
// POST { action: "delete_account" }        -> { ok: true }; removes the covers,
//                                             the Google grant and the user (all
//                                             rows cascade). Drive is not touched.
//
// Secrets: GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, TOKEN_ENCRYPTION_KEY
// (base64, 32 bytes). SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are built in.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "npm:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

function env(name: string): string {
  const v = Deno.env.get(name);
  if (!v) throw new Error(`Missing secret ${name}`);
  return v;
}

// ---- AES-GCM encryption of the refresh token --------------------------------
const b64 = (bytes: Uint8Array) => btoa(String.fromCharCode(...bytes));
const unb64 = (s: string) => Uint8Array.from(atob(s), (c) => c.charCodeAt(0));

let keyPromise: Promise<CryptoKey> | null = null;
function encryptionKey(): Promise<CryptoKey> {
  keyPromise ??= (async () => {
    const raw = unb64(env("TOKEN_ENCRYPTION_KEY"));
    if (raw.length !== 32) {
      throw new Error("TOKEN_ENCRYPTION_KEY must be 32 bytes (base64)");
    }
    return crypto.subtle.importKey("raw", raw, "AES-GCM", false, [
      "encrypt",
      "decrypt",
    ]);
  })();
  return keyPromise;
}

async function encrypt(plain: string): Promise<string> {
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const data = await crypto.subtle.encrypt(
    { name: "AES-GCM", iv },
    await encryptionKey(),
    new TextEncoder().encode(plain),
  );
  return `${b64(iv)}.${b64(new Uint8Array(data))}`;
}

async function decrypt(stored: string): Promise<string> {
  const [iv, data] = stored.split(".");
  const plain = await crypto.subtle.decrypt(
    { name: "AES-GCM", iv: unb64(iv) },
    await encryptionKey(),
    unb64(data),
  );
  return new TextDecoder().decode(plain);
}

// ---- Account deletion ---------------------------------------------------------
type Admin = ReturnType<typeof createClient>;

// Best effort: a token Google already dropped must not block the deletion.
async function revokeGoogleGrant(admin: Admin, userId: string): Promise<void> {
  const { data: row, error } = await admin
    .from("google_tokens")
    .select("refresh_token_encrypted")
    .eq("user_id", userId)
    .maybeSingle();
  if (error) throw error;
  if (!row) return;
  try {
    const res = await fetch("https://oauth2.googleapis.com/revoke", {
      method: "POST",
      headers: { "Content-Type": "application/x-www-form-urlencoded" },
      body: new URLSearchParams({
        token: await decrypt(row.refresh_token_encrypted),
      }),
    });
    if (!res.ok) console.warn("google revoke failed", res.status);
  } catch (e) {
    console.warn("google revoke failed", e);
  }
}

// Must run before deleteUser: Supabase refuses to delete a user who still
// owns storage objects.
async function removeCovers(admin: Admin, userId: string): Promise<void> {
  const covers = admin.storage.from("covers");
  while (true) {
    const { data, error } = await covers.list(userId, { limit: 100 });
    if (error) throw error;
    if (!data.length) return;
    const removed = await covers.remove(data.map((f) => `${userId}/${f.name}`));
    if (removed.error) throw removed.error;
    if (!removed.data.length) throw new Error("covers could not be removed");
  }
}

// ---- Handler ----------------------------------------------------------------
Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "method_not_allowed" }, 405);

  try {
    const admin = createClient(
      env("SUPABASE_URL"),
      env("SUPABASE_SERVICE_ROLE_KEY"),
      { auth: { persistSession: false } },
    );

    // Who is calling? (verify_jwt already checked the signature.)
    const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer /i, "");
    const { data: userData } = await admin.auth.getUser(jwt);
    const user = userData?.user;
    if (!user) return json({ error: "unauthorized" }, 401);

    const body = await req.json().catch(() => ({}));
    const action = typeof body.action === "string" ? body.action : "";

    if (action === "store") {
      const token = body.refresh_token;
      if (typeof token !== "string" || token.length < 10) {
        return json({ error: "invalid_refresh_token" }, 400);
      }
      const { error } = await admin.from("google_tokens").upsert({
        user_id: user.id,
        refresh_token_encrypted: await encrypt(token),
        scope: typeof body.scope === "string" ? body.scope : null,
        updated_at: new Date().toISOString(),
      });
      if (error) throw error;
      return json({ ok: true });
    }

    if (action === "access_token") {
      const { data: row, error } = await admin
        .from("google_tokens")
        .select("refresh_token_encrypted")
        .eq("user_id", user.id)
        .maybeSingle();
      if (error) throw error;
      if (!row) return json({ error: "reauth" }, 409);

      const res = await fetch("https://oauth2.googleapis.com/token", {
        method: "POST",
        headers: { "Content-Type": "application/x-www-form-urlencoded" },
        body: new URLSearchParams({
          client_id: env("GOOGLE_CLIENT_ID"),
          client_secret: env("GOOGLE_CLIENT_SECRET"),
          refresh_token: await decrypt(row.refresh_token_encrypted),
          grant_type: "refresh_token",
        }),
      });
      const google = await res.json();
      if (!res.ok) {
        // Revoked or expired: forget it so the app asks for a new sign-in.
        if (google.error === "invalid_grant") {
          await admin.from("google_tokens").delete().eq("user_id", user.id);
          return json({ error: "reauth" }, 409);
        }
        console.error("google token error", google.error);
        return json({ error: "google_error" }, 502);
      }
      return json({
        access_token: google.access_token,
        expires_in: google.expires_in,
      });
    }

    if (action === "revoke") {
      const { error } = await admin
        .from("google_tokens")
        .delete()
        .eq("user_id", user.id);
      if (error) throw error;
      return json({ ok: true });
    }

    if (action === "delete_account") {
      await revokeGoogleGrant(admin, user.id);
      await removeCovers(admin, user.id);
      const { error } = await admin.auth.admin.deleteUser(user.id);
      if (error) throw error;
      return json({ ok: true });
    }

    return json({ error: "unknown_action" }, 400);
  } catch (e) {
    console.error(e);
    return json({ error: "server_error" }, 500);
  }
});
