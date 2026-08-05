import "server-only";
import { NextRequest, NextResponse } from "next/server";
import { cookies } from "next/headers";

export async function GET(request: NextRequest) {
  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;

  if (!token) {
    return new NextResponse(null, { status: 401 });
  }

  const baseUrl = process.env.BACKEND_API_URL;
  if (!baseUrl) {
    return new NextResponse(null, { status: 500 });
  }

  // Forward all filter query params to the backend as-is
  const { searchParams } = new URL(request.url);
  const backendUrl = new URL(`${baseUrl}/admin/audit-logs/export`);
  for (const [key, value] of searchParams.entries()) {
    backendUrl.searchParams.set(key, value);
  }

  const backendResponse = await fetch(backendUrl.toString(), {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  });

  // 400 = row count exceeds _MAX_EXPORT_ROWS — pass JSON error body through
  if (backendResponse.status === 400) {
    const body = await backendResponse.json();
    return NextResponse.json(body, { status: 400 });
  }

  if (!backendResponse.ok) {
    return new NextResponse(null, { status: backendResponse.status });
  }

  // Success — stream the CSV buffer straight to the browser
  const contentType =
    backendResponse.headers.get("content-type") ?? "text/csv";
  const contentDisposition =
    backendResponse.headers.get("content-disposition") ??
    "attachment; filename=audit_logs_export.csv";
  const csvBuffer = await backendResponse.arrayBuffer();

  return new NextResponse(csvBuffer, {
    status: 200,
    headers: {
      "Content-Type": contentType,
      "Content-Disposition": contentDisposition,
    },
  });
}
