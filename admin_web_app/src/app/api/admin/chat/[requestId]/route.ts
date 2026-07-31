import "server-only";
import { NextRequest, NextResponse } from "next/server";
import { cookies } from "next/headers";

export async function GET(
  _request: NextRequest,
  { params }: { params: Promise<{ requestId: string }> }
) {
  const { requestId } = await params;

  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;

  if (!token) {
    return NextResponse.json({ detail: "Unauthorized" }, { status: 401 });
  }

  const baseUrl = process.env.BACKEND_API_URL;
  if (!baseUrl) {
    return NextResponse.json(
      { detail: "BACKEND_API_URL not configured" },
      { status: 500 }
    );
  }

  const backendResponse = await fetch(
    `${baseUrl}/admin/chat-history/${encodeURIComponent(requestId)}`,
    {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    }
  );

  const body = await backendResponse.json();

  return NextResponse.json(body, { status: backendResponse.status });
}
