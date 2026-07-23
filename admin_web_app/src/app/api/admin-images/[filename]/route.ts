import "server-only";
import { NextRequest, NextResponse } from "next/server";
import { cookies } from "next/headers";

export async function GET(
  request: NextRequest,
  { params }: { params: Promise<{ filename: string }> }
) {
  const { filename } = await params;
  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;

  if (!token) {
    return new NextResponse(null, { status: 401 });
  }

  const baseUrl = process.env.BACKEND_API_URL;
  if (!baseUrl) {
    return new NextResponse(null, { status: 500 });
  }

  const backendResponse = await fetch(
    `${baseUrl}/admin/users/image/${encodeURIComponent(filename)}`,
    {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    }
  );

  if (!backendResponse.ok) {
    return new NextResponse(null, { status: backendResponse.status });
  }

  const contentType =
    backendResponse.headers.get("content-type") ?? "application/octet-stream";
  const imageBuffer = await backendResponse.arrayBuffer();

  return new NextResponse(imageBuffer, {
    status: 200,
    headers: {
      "Content-Type": contentType,
    },
  });
}
