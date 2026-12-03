import { WorkspaceAccessError } from "@/lib/supabase";
import { buildDigest } from "@/lib/digest";
import { createClaudeClient, explainProjectRisk } from "@/lib/claude";

export const dynamic = "force-dynamic";

interface ExplainRequestBody {
  projectId: number;
}

export async function POST(req: Request) {
  const body = (await req.json()) as ExplainRequestBody;

  if (typeof body.projectId !== "number") {
    return new Response("Missing projectId", { status: 400 });
  }

  let digest;
  try {
    digest = await buildDigest();
  } catch (error) {
    if (error instanceof WorkspaceAccessError) {
      return new Response(error.message, { status: error.status });
    }
    throw error;
  }
  const project = digest.projects.find((p) => p.id === body.projectId);

  if (!project) {
    return new Response("Project not found", { status: 404 });
  }

  const client = createClaudeClient();
  const explanation = await explainProjectRisk({ client, digest, project });

  return Response.json({ explanation });
}
