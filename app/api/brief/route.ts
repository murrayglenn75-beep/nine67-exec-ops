import { WorkspaceAccessError } from "@/lib/supabase";
import { buildDigest } from "@/lib/digest";
import { createClaudeClient, generateWeeklyBrief } from "@/lib/claude";

export const dynamic = "force-dynamic";

export async function POST() {
  let digest;
  try {
    digest = await buildDigest();
  } catch (error) {
    if (error instanceof WorkspaceAccessError) {
      return new Response(error.message, { status: error.status });
    }
    throw error;
  }
  const client = createClaudeClient();
  const brief = await generateWeeklyBrief({ client, digest });

  return Response.json({ brief });
}
