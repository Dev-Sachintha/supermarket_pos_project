import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function jsonResponse(body: unknown, status = 200) {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  if (req.method !== "POST") {
    return jsonResponse({ error: "Method not allowed." }, 405);
  }

  try {
    const authorization = req.headers.get("Authorization");

    if (!authorization?.startsWith("Bearer ")) {
      return jsonResponse({ error: "Authentication required." }, 401);
    }

    const token = authorization.substring(7);
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const publicKey =
      Deno.env.get("SUPABASE_ANON_KEY") ??
      Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !publicKey || !serviceRoleKey) {
      console.error("Missing Supabase environment variables.");
      return jsonResponse({ error: "Server configuration error." }, 500);
    }

    const userClient = createClient(supabaseUrl, publicKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
      global: {
        headers: { Authorization: `Bearer ${token}` },
      },
    });

    const { data: authData, error: authError } =
      await userClient.auth.getUser(token);

    if (authError || !authData.user) {
      return jsonResponse({ error: "Invalid or expired session." }, 401);
    }

    // Only an approved Admin can manage Cashier accounts.
    const { data: adminProfile, error: adminError } = await userClient
      .from("profiles")
      .select("role, approval_status")
      .eq("id", authData.user.id)
      .maybeSingle();

    if (
      adminError ||
      !adminProfile ||
      String(adminProfile.role).toLowerCase() !== "admin" ||
      adminProfile.approval_status !== "approved"
    ) {
      return jsonResponse({ error: "Approved Admin access required." }, 403);
    }

    let body: Record<string, unknown>;

    try {
      const parsed = await req.json();

      if (!parsed || typeof parsed !== "object" || Array.isArray(parsed)) {
        return jsonResponse({ error: "Invalid request body." }, 400);
      }

      body = parsed as Record<string, unknown>;
    } catch {
      return jsonResponse({ error: "Invalid JSON request." }, 400);
    }

    const userId = typeof body.user_id === "string" ? body.user_id.trim() : "";

    const status =
      typeof body.status === "string" ? body.status.trim().toLowerCase() : "";

    if (!userId || !["approved", "rejected"].includes(status)) {
      return jsonResponse(
        {
          error: "Valid user_id and status (approved/rejected) are required.",
        },
        400,
      );
    }

    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });

    const { data: cashier, error: cashierError } = await adminClient
      .from("profiles")
      .select("id, username, role, approval_status")
      .eq("id", userId)
      .maybeSingle();

    if (cashierError || !cashier) {
      return jsonResponse({ error: "Cashier account not found." }, 404);
    }

    if (String(cashier.role).toLowerCase() !== "cashier") {
      return jsonResponse(
        {
          error: "Only Cashier accounts can be approved or rejected.",
        },
        400,
      );
    }

    const { error: updateError } = await adminClient
      .from("profiles")
      .update({ approval_status: status })
      .eq("id", userId);

    if (updateError) {
      console.error("Approval update failed:", updateError.message);
      return jsonResponse({ error: "Unable to update Cashier approval." }, 500);
    }

    return jsonResponse({
      success: true,
      message: `Cashier account ${status} successfully.`,
      user: {
        id: cashier.id,
        username: cashier.username,
        approval_status: status,
      },
    });
  } catch (error) {
    console.error("manage-cashier error:", error);
    return jsonResponse({ error: "Unable to manage Cashier account." }, 500);
  }
});
