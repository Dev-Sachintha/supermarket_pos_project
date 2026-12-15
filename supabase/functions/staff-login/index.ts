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
    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const publicKey =
      Deno.env.get("SUPABASE_ANON_KEY") ??
      Deno.env.get("SUPABASE_PUBLISHABLE_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

    if (!supabaseUrl || !publicKey || !serviceRoleKey) {
      console.error("Required environment variables are missing.");
      return jsonResponse({ error: "Server configuration error." }, 500);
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

    const username =
      typeof body.username === "string"
        ? body.username.trim().toLowerCase()
        : "";

    const password = typeof body.password === "string" ? body.password : "";

    const requestedRole =
      typeof body.requested_role === "string"
        ? body.requested_role.trim().toLowerCase()
        : "";

    if (!username || !password || !requestedRole) {
      return jsonResponse(
        {
          error: "Username, password and account type are required.",
        },
        400,
      );
    }

    if (
      username.length > 30 ||
      !/^[a-z0-9_]{3,30}$/.test(username) ||
      password.length > 256 ||
      !["admin", "cashier"].includes(requestedRole)
    ) {
      return jsonResponse({ error: "Invalid login details." }, 400);
    }

    // Service role is used only on the server.
    const adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });

    // Find the staff account by username.
    const { data: profile, error: profileError } = await adminClient
      .from("profiles")
      .select("id, username, role, full_name, display_name, approval_status")
      .eq("username", username)
      .maybeSingle();

    if (profileError) {
      console.error("Profile lookup failed:", profileError.message);
      return jsonResponse({ error: "Unable to process login." }, 500);
    }

    if (!profile) {
      return jsonResponse({ error: "Invalid username or password." }, 401);
    }

    const actualRole = String(profile.role ?? "")
      .trim()
      .toLowerCase();

    if (actualRole !== requestedRole) {
      return jsonResponse(
        {
          error: "Invalid username or password for the selected account type.",
        },
        401,
      );
    }

    if (profile.approval_status !== "approved") {
      if (profile.approval_status === "pending") {
        return jsonResponse(
          {
            error: "Your account is waiting for Admin approval.",
            approval_status: "pending",
          },
          403,
        );
      }

      return jsonResponse(
        {
          error: "Your account has been rejected or disabled. Contact Admin.",
          approval_status: profile.approval_status,
        },
        403,
      );
    }

    // Retrieve the email securely from Supabase Auth.
    const { data: authData, error: authUserError } =
      await adminClient.auth.admin.getUserById(profile.id);

    if (authUserError || !authData.user?.email) {
      console.error("Auth user lookup failed:", authUserError?.message);
      return jsonResponse({ error: "Unable to process login." }, 500);
    }

    // Verify password using Supabase Auth.
    const authClient = createClient(supabaseUrl, publicKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });

    const { data: loginData, error: loginError } =
      await authClient.auth.signInWithPassword({
        email: authData.user.email,
        password,
      });

    if (loginError || !loginData.session || !loginData.user) {
      return jsonResponse({ error: "Invalid username or password." }, 401);
    }

    // Recheck approval after password verification.
    const { data: latestProfile, error: latestError } = await adminClient
      .from("profiles")
      .select("role, approval_status")
      .eq("id", profile.id)
      .maybeSingle();

    if (
      latestError ||
      !latestProfile ||
      latestProfile.approval_status !== "approved" ||
      String(latestProfile.role ?? "").toLowerCase() !== requestedRole
    ) {
      await authClient.auth.signOut();

      return jsonResponse(
        {
          error: "Account approval could not be verified. Contact Admin.",
        },
        403,
      );
    }

    const displayName =
      String(profile.display_name ?? "").trim() ||
      String(profile.full_name ?? "").trim() ||
      "Staff";

    return jsonResponse({
      success: true,
      session: {
        access_token: loginData.session.access_token,
        refresh_token: loginData.session.refresh_token,
        expires_in: loginData.session.expires_in,
        token_type: loginData.session.token_type,
      },
      user: {
        id: profile.id,
        username: profile.username,
        role: requestedRole,
        display_name: displayName,
      },
    });
  } catch (error) {
    console.error("staff-login error:", error);
    return jsonResponse({ error: "Unable to process login." }, 500);
  }
});
