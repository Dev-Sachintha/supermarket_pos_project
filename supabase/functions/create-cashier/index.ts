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

  let createdUserId: string | null = null;
  let adminClient: ReturnType<typeof createClient> | null = null;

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
      console.error("Required Supabase environment variables are missing.");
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

    // Verify the logged-in Admin.
    const { data: userData, error: userError } =
      await userClient.auth.getUser(token);

    if (userError || !userData.user) {
      return jsonResponse({ error: "Invalid or expired session." }, 401);
    }

    const { data: profile, error: profileError } = await userClient
      .from("profiles")
      .select("role, approval_status")
      .eq("id", userData.user.id)
      .maybeSingle();

    if (profileError || !profile) {
      console.error("Admin profile lookup failed:", profileError?.message);
      return jsonResponse({ error: "Unable to verify Admin access." }, 403);
    }

    if (
      profile.role?.trim().toLowerCase() !== "admin" ||
      profile.approval_status !== "approved"
    ) {
      return jsonResponse(
        {
          error: "Only approved Admin accounts can create Cashiers.",
        },
        403,
      );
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

    const fullName =
      typeof body.full_name === "string" ? body.full_name.trim() : "";

    const username =
      typeof body.username === "string"
        ? body.username.trim().toLowerCase()
        : "";

    const email =
      typeof body.email === "string" ? body.email.trim().toLowerCase() : "";

    const password = typeof body.password === "string" ? body.password : "";

    if (!fullName || !username || !email || !password) {
      return jsonResponse(
        {
          error: "Full name, username, email and password are required.",
        },
        400,
      );
    }

    if (fullName.length > 150 || username.length > 30 || email.length > 254) {
      return jsonResponse({ error: "Input is too long." }, 400);
    }

    if (!/^[a-z0-9_]+$/.test(username) || username.length < 3) {
      return jsonResponse(
        {
          error:
            "Username must be 3-30 characters and contain only letters, numbers and underscores.",
        },
        400,
      );
    }

    if (!/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
      return jsonResponse({ error: "Invalid email address." }, 400);
    }

    if (password.length < 8) {
      return jsonResponse(
        {
          error: "Password must contain at least 8 characters.",
        },
        400,
      );
    }

    // Service-role key is used only inside this server function.
    adminClient = createClient(supabaseUrl, serviceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });

    // Check username availability.
    const { data: existingUsername, error: usernameError } = await adminClient
      .from("profiles")
      .select("id")
      .ilike("username", username)
      .limit(1)
      .maybeSingle();

    if (usernameError) {
      console.error("Username lookup failed:", usernameError.message);
      return jsonResponse(
        { error: "Unable to check username availability." },
        500,
      );
    }

    if (existingUsername) {
      return jsonResponse({ error: "This username is already taken." }, 409);
    }

    // Create the Supabase Auth account.
    const { data, error } = await adminClient.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: {
        full_name: fullName,
      },
    });

    if (error || !data.user) {
      return jsonResponse(
        {
          error: error?.message ?? "Cashier account creation failed.",
        },
        400,
      );
    }

    createdUserId = data.user.id;

    // The existing handle_new_user() trigger creates the profile.
    // Set username and keep the new Cashier pending.
    const { data: updatedProfile, error: updateError } = await adminClient
      .from("profiles")
      .update({
        full_name: fullName,
        display_name: fullName,
        username,
        role: "cashier",
        approval_status: "pending",
      })
      .eq("id", createdUserId)
      .select("id, username, role, approval_status")
      .maybeSingle();

    if (updateError || !updatedProfile) {
      console.error(
        "Cashier profile update failed:",
        updateError?.message ?? "Profile not found.",
      );

      // Roll back the Auth account if profile creation/update failed.
      const { error: deleteError } =
        await adminClient.auth.admin.deleteUser(createdUserId);

      if (deleteError) {
        console.error("Rollback failed:", deleteError.message);
      }

      createdUserId = null;

      return jsonResponse(
        {
          error:
            "Cashier profile could not be saved. Account creation was cancelled.",
        },
        500,
      );
    }

    return jsonResponse(
      {
        success: true,
        message: "Cashier account created and is waiting for Admin approval.",
        user: {
          id: data.user.id,
          email: data.user.email,
          full_name: fullName,
          username: updatedProfile.username,
          role: updatedProfile.role,
          approval_status: updatedProfile.approval_status,
        },
      },
      201,
    );
  } catch (error) {
    console.error("create-cashier error:", error);

    // Attempt cleanup if an unexpected error occurs after user creation.
    if (createdUserId && adminClient) {
      const { error: deleteError } =
        await adminClient.auth.admin.deleteUser(createdUserId);

      if (deleteError) {
        console.error("Rollback failed:", deleteError.message);
      }
    }

    return jsonResponse(
      {
        error: "Unable to create cashier account.",
      },
      500,
    );
  }
});
