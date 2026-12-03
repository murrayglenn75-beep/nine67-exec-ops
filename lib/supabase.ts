import { createServerClient } from "@supabase/ssr";
import { cookies } from "next/headers";

export class WorkspaceAccessError extends Error {
  constructor(public readonly status: 401 | 403, message: string) {
    super(message);
    this.name = "WorkspaceAccessError";
  }
}

/** User JWT and read-only RLS apply to every dashboard and AI digest read. */
export async function createServerSupabaseClient() {
  const url = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const key = process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;
  if (!url || !key) throw new Error("Missing public Supabase configuration");

  const cookieStore = await cookies();
  const client = createServerClient(url, key, {
    cookies: {
      getAll: () => cookieStore.getAll(),
      // The request proxy owns session refresh; Server Components cannot write cookies.
      setAll: () => {},
    },
  });
  const { data: { user }, error } = await client.auth.getUser();
  if (error || !user) throw new WorkspaceAccessError(401, "Sign in required");

  const { data: membership, error: membershipError } = await client
    .from("signal_workspace_memberships")
    .select("workspace_id")
    .eq("user_id", user.id)
    .maybeSingle();
  if (membershipError) throw new Error("Unable to verify workspace access");
  if (!membership) throw new WorkspaceAccessError(403, "Workspace access required");

  return client;
}
