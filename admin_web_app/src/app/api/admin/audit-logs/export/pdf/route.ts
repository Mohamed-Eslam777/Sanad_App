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

  const { searchParams } = new URL(request.url);
  const backendUrl = new URL(`${baseUrl}/admin/audit-logs/export/pdf`);
  for (const [key, value] of searchParams.entries()) {
    backendUrl.searchParams.set(key, value);
  }

  const backendResponse = await fetch(backendUrl.toString(), {
    headers: {
      Authorization: `Bearer ${token}`,
    },
  });

  if (!backendResponse.ok) {
    return new NextResponse(null, { status: backendResponse.status });
  }

  const contentType =
    backendResponse.headers.get("content-type") ?? "application/pdf";
  const contentDisposition =
    backendResponse.headers.get("content-disposition") ??
    "attachment; filename=audit_logs_report.pdf";
  const pdfBuffer = await backendResponse.arrayBuffer();

  return new NextResponse(pdfBuffer, {
    status: 200,
    headers: {
      "Content-Type": contentType,
      "Content-Disposition": contentDisposition,
    },
  });
}
