// delete-account: deletes the signed-in user who calls it.
//
// The app calls this with its normal session token:
//   supabase.functions.invoke("delete-account")
//
// 1. Read the caller's JWT from the Authorization header.
// 2. Ask Supabase Auth who that token belongs to (this verifies it).
// 3. Delete that user with the service role key.
//
// Deleting the auth user cascades in the database:
//   auth.users -> profiles -> reviews   (rows removed)
//   dishes.created_by                   (set to NULL, dish stays)
//
// SUPABASE_URL and SUPABASE_SERVICE_ROLE_KEY are provided to every Edge
// Function automatically by Supabase. The service role key never leaves
// the server and is never in the iOS app.

import { createClient } from "npm:@supabase/supabase-js@2";

const json = (body: unknown, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });

Deno.serve(async (req) => {
  if (req.method !== "POST") {
    return json({ error: "Use POST" }, 405);
  }

  const authHeader = req.headers.get("Authorization") ?? "";
  const jwt = authHeader.replace(/^Bearer\s+/i, "").trim();
  if (!jwt) {
    return json({ error: "Missing Authorization header" }, 401);
  }

  const admin = createClient(
    Deno.env.get("SUPABASE_URL")!,
    Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
    { auth: { persistSession: false, autoRefreshToken: false } },
  );

  // Verifies the token's signature and expiry, and returns its user.
  const { data, error: userError } = await admin.auth.getUser(jwt);
  if (userError || !data?.user) {
    return json({ error: "Invalid or expired session" }, 401);
  }

  const { error: deleteError } = await admin.auth.admin.deleteUser(data.user.id);
  if (deleteError) {
    console.error("deleteUser failed", deleteError);
    return json({ error: "Could not delete account" }, 500);
  }

  return json({ deleted: true });
});
