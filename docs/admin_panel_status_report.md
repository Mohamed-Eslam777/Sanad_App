# Admin Web Panel — Status Report

> **Audit date:** 2026-07-22  
> **Scope:** `admin_web_app/` (Next.js frontend) ↔ `backend/app/routes/admin.py`, `admin_roles.py`, `reports.py` (FastAPI backend)  
> **Type:** Read-only codebase inspection — no files were modified.

---

## 1. Existing Pages

The admin web app is a Next.js App Router project with `[locale]` dynamic segment (ar/en). All routes live under `admin_web_app/src/app/[locale]/`.

| Route | Purpose | Backend endpoint(s) used | Has permission-level check? |
|---|---|---|---|
| `/{locale}/` | Redirect — immediately `redirect()`s to `/{locale}/login`. No UI rendered. | None | N/A |
| `/{locale}/login` | Login form (email + password). Calls `loginAction()` server action which POSTs credentials to `/login/` and stores `access_token` + `refresh_token` as httpOnly cookies. On success, redirects to `/dashboard`. | `POST /login/` | N — any user with valid credentials can log in (no role check on the login page itself) |
| `/{locale}/dashboard` | Placeholder dashboard. Calls `requireAdminSession(locale)` from `dal.ts`, which fetches `GET /admin/dashboard` with the Bearer token. Renders a static title + subtitle card. **Does not display any of the stats returned by the endpoint.** | `GET /admin/dashboard` | Partial — see Section 2 |

**Total existing pages: 3** (1 redirect, 1 login form, 1 placeholder dashboard).  
**No nested routes** exist under `/dashboard` — there are no sub-pages for users, verifications, reports, audit logs, roles, or any other feature.

---

## 2. Current RBAC Enforcement Summary

The admin panel uses a two-layer architecture: a Next.js middleware (`proxy.ts`) for fast UX redirects, and a server-side Data Access Layer (`dal.ts`) for authoritative backend validation.

### Layer 1: `proxy.ts` (Next.js Middleware)

**What it checks:** Cookie _presence_ only — not validity, not role, not permissions.

```typescript
// proxy.ts lines 12, 28-34
const PROTECTED_SEGMENTS = ["dashboard"];

if (
  PROTECTED_SEGMENTS.includes(firstContentSegment) &&
  !request.cookies.has("access_token")
) {
  const loginUrl = new URL(`/${locale}/login`, request.url);
  return NextResponse.redirect(loginUrl);
}
```

**Verdict:** This is a UX convenience redirect. It checks `request.cookies.has("access_token")` — a boolean existence test. It does **not** validate the token, decode the JWT, check the `role` claim, or inspect any permission. An expired or forged cookie name would pass this check.

### Layer 2: `dal.ts` (Data Access Layer)

**What it checks:** Token existence → sends it to the backend → backend rejects or accepts.

```typescript
// dal.ts lines 17-39
export async function requireAdminSession(locale: string): Promise<unknown> {
  const cookieStore = await cookies();
  const token = cookieStore.get("access_token")?.value;

  if (!token) {
    redirect(`/${locale}/login`);
  }

  try {
    const data = await apiFetch("/admin/dashboard", {
      headers: {
        Authorization: `Bearer ${token}`,
      },
    });
    return data;
  } catch {
    redirect(`/${locale}/login`);
  }
}
```

**Verdict:** This is the real authorization boundary, but it is **authentication-only from the frontend's perspective**. It confirms "is this a valid admin JWT?" by calling `GET /admin/dashboard`, which on the backend uses `get_current_admin` (not `require_permission`). The backend's `get_current_admin` verifies:

1. JWT is valid and not expired
2. JWT `role` claim is `"admin"` (fast pre-check)
3. DB confirms `user.role == "admin"` and `user.is_active == True`
4. If super-admin email → full access; otherwise loads `AdminRole` + `AdminPermission` rows

However, `dal.ts` **does not pass a resource/action permission requirement** — it only confirms "is this person an admin at all?" The `DashboardPage` calls `requireAdminSession()` and renders regardless of which admin role (verification_admin, content_admin, reports_admin, super_admin) the user holds. **There is no per-page or per-feature permission gating on the frontend.**

### Backend RBAC (for reference)

The backend has a mature, fine-grained permission system in `app/core/rbac.py`:

- `require_permission(resource, action)` — dependency factory checking `can_view`, `can_action`, or `can_delete` on a per-resource basis
- Resources: `users`, `verifications`, `reports`, `audit_logs`, `settings`
- Actions: `view`, `action`, `delete`
- Super-admin (ENV email) bypasses all permission checks
- DB-backed roles: `verification_admin`, `content_admin`, `reports_admin`

**This permission system is fully operational on the backend but has zero frontend integration** — the web app never calls any endpoint that uses `require_permission()` (except the dashboard endpoint which uses the weaker `get_current_admin`).

---

## 3. Backend Admin Endpoints With No Admin UI Yet

The backend exposes **19 admin-capable endpoints** across 3 route files. Only **1** is consumed by the frontend (`GET /admin/dashboard`), and even that endpoint's response data is discarded (not rendered).

### `admin.py` — prefix `/admin`

| Endpoint | Method | Purpose | Permission | Has UI? |
|---|---|---|---|---|
| `/admin/dashboard` | GET | Aggregated platform stats (active requests, pending verifications, open reports, stale requests, totals) | `get_current_admin` (any admin) | **Partial** — called by `dal.ts` but response data is NOT rendered |
| `/admin/users` | GET | Paginated, filterable user list | `users.view` | ❌ No |
| `/admin/users/{user_id}` | GET | User detail (with volunteer stats if applicable) | `users.view` | ❌ No |
| `/admin/users/{user_id}/status` | PATCH | Ban / unban a user | `users.action` | ❌ No |
| `/admin/users/{user_id}` | DELETE | Soft-delete user (anonymise PII) | `users.delete` | ❌ No |
| `/admin/users/{user_id}/message` | POST | Send warning message to user (audit-logged) | `users.action` | ❌ No |
| `/admin/verifications/pending` | GET | List volunteers awaiting verification | `verifications.view` | ❌ No |
| `/admin/verifications/{volunteer_id}/approve` | PATCH | Approve volunteer verification | `verifications.action` | ❌ No |
| `/admin/verifications/{volunteer_id}/reject` | PATCH | Reject volunteer verification (deactivates account) | `verifications.action` | ❌ No |
| `/admin/verifications/approved` | GET | List verified volunteers | `verifications.view` | ❌ No |
| `/admin/volunteers/performance` | GET | Volunteer performance metrics (ratings, completion, cancellation) | `users.view` | ❌ No |
| `/admin/users/image/{filename}` | GET | Serve user ID card / selfie images | `users.view` | ❌ No |
| `/admin/audit-logs` | GET | Paginated, filterable audit log viewer | `audit_logs.view` | ❌ No |

### `admin_roles.py` — prefix `/admin`

| Endpoint | Method | Purpose | Permission | Has UI? |
|---|---|---|---|---|
| `/admin/roles` | GET | List all DB-backed admin roles | `settings.action` (super-admin only) | ❌ No |
| `/admin/roles/{role_id}/permissions` | GET | List permissions for a specific role | `settings.action` (super-admin only) | ❌ No |
| `/admin/users/{user_id}/role` | PATCH | Assign or revoke an admin role | `settings.action` (super-admin only) | ❌ No |

### `reports.py` — prefix `/reports`

| Endpoint | Method | Purpose | Permission | Has UI? |
|---|---|---|---|---|
| `/reports/` | GET | List all user reports (paginated) | `reports.view` | ❌ No |
| `/reports/{report_id}` | GET | Single report detail | `reports.view` | ❌ No |
| `/reports/{report_id}/resolve` | PATCH | Mark report as resolved | `reports.action` | ❌ No |
| `/reports/{report_id}/dismiss` | PATCH | Dismiss a report | `reports.action` | ❌ No |

**Summary: 18 of 19 admin endpoints have no corresponding UI.** The one endpoint that is called (`GET /admin/dashboard`) has its response data discarded.

---

## 4. Recommended Missing Pages (Prioritized)

Based on backend capabilities that **already exist and are production-ready**, the following pages should be built. Ordered by operational impact:

### Priority 1 — Critical (Ops blocked without these)

| # | Page | Backend endpoints ready | Why critical |
|---|---|---|---|
| 1 | **Dashboard (functional)** | `GET /admin/dashboard` | The endpoint returns 9 real-time metrics (active requests, pending verifications, open reports, stale requests, totals). Currently the response is fetched and thrown away. The dashboard page should render stat cards, counters, and trend indicators. |
| 2 | **Volunteer Verification Queue** | `GET /admin/verifications/pending`, `PATCH .../approve`, `PATCH .../reject`, `GET /admin/users/image/{filename}` | Volunteers cannot serve help requests until verified. Without this page, admins must use raw API calls to approve volunteers — a major operational bottleneck. |
| 3 | **User Management** | `GET /admin/users`, `GET /admin/users/{user_id}`, `PATCH .../status`, `POST .../message`, `DELETE /admin/users/{user_id}` | Admins have no way to search, view, ban/unban, or soft-delete users through the web panel. All 5 endpoints exist with full RBAC and audit logging. |

### Priority 2 — High (Safety / compliance)

| # | Page | Backend endpoints ready | Why important |
|---|---|---|---|
| 4 | **Reports / Moderation** | `GET /reports/`, `GET /reports/{id}`, `PATCH .../resolve`, `PATCH .../dismiss` | User-submitted abuse reports pile up with no admin UI to review and act on them. Both resolve and dismiss actions are audit-logged on the backend. |
| 5 | **Audit Log Viewer** | `GET /admin/audit-logs` | The backend records every admin action (ban, verify, delete, role change) in an immutable audit log. There is no UI to view this trail, making compliance auditing impossible. |

### Priority 3 — Important (Admin governance)

| # | Page | Backend endpoints ready | Why important |
|---|---|---|---|
| 6 | **Roles & Permissions Management** | `GET /admin/roles`, `GET /admin/roles/{id}/permissions`, `PATCH /admin/users/{id}/role` | Super-admin can assign/revoke admin roles via API, but has no UI. This is required for onboarding new admins (verification_admin, content_admin, reports_admin). |
| 7 | **Volunteer Performance / Analytics** | `GET /admin/volunteers/performance`, `GET /admin/verifications/approved` | Performance metrics (ratings, completion rate, cancellation rate) and verified volunteer lists exist but cannot be viewed. Useful for quality monitoring. |

---

## 5. Open Gaps / Risks

### 🔴 Critical

| # | Gap | Detail |
|---|---|---|
| 1 | **Frontend has zero per-permission authorization** | `dal.ts` only checks "is this person any admin?" — it does not check resource-level permissions. A `verification_admin` who should only see verifications could access any future page. When building new pages, each must call a permission-appropriate endpoint (e.g., `require_permission("users", "view")`) **and** the frontend should conditionally render navigation/actions based on the admin's role. |
| 2 | **Login action accepts ANY valid user, not just admins** | `loginAction()` in `actions.ts` POSTs to `/login/` (the general auth endpoint) and stores the token regardless of the user's role. A regular `individual` or `volunteer` user could log in successfully. The subsequent `GET /admin/dashboard` call from `dal.ts` would reject them (backend checks `role == "admin"`), but they would still have cookies set. The login should either: (a) use a dedicated admin login endpoint, or (b) check the role in the `LoginResponse` before setting cookies. |
| 3 | **Dashboard data is fetched but discarded** | `requireAdminSession()` fetches `GET /admin/dashboard` and returns the `DashboardStats` object, but `DashboardPage` calls `await requireAdminSession(locale)` and ignores the return value. The 9 stat counters (active_requests, pending_verifications, open_reports, etc.) are never rendered. |

### 🟡 Moderate

| # | Gap | Detail |
|---|---|---|
| 4 | **No logout mechanism** | The admin panel has no sign-out button or action. The backend has `POST /auth/logout` to revoke the refresh token, but the frontend never calls it and doesn't clear cookies. An admin must manually delete cookies to log out. |
| 5 | **No token refresh handling** | The login stores a `refresh_token` cookie, but nothing in the admin web app ever calls `POST /auth/refresh` to rotate it. When the access token expires (configured via `maxAge: 86400` = 24h), the admin will be silently redirected to login with no refresh attempt. |
| 6 | **No error display on login failure** | `loginAction()` throws generic JavaScript `Error` objects on validation failure, and calls `apiFetch()` which throws on non-2xx responses. There is no `useFormState` or error boundary in the login page to display these errors to the user — failed logins produce an unhandled error. |
| 7 | **Navigation sidebar missing** | There is no shared layout, sidebar, or navigation component for the dashboard area. Each new page under `/dashboard` would need its own navigation. A dashboard layout with a sidebar should be created before building feature pages. |

### 🟢 Low / Informational

| # | Gap | Detail |
|---|---|---|
| 8 | **i18n coverage is minimal** | Only `LoginPage` and `DashboardPage` have translation keys (4 keys each in `ar.json`/`en.json`). Every new page will need corresponding translation entries. |
| 9 | **No `next.config.ts` middleware export** | The file `proxy.ts` in `src/` is named `proxy.ts`, not `middleware.ts`. Next.js requires the middleware file to be named `middleware.ts` (or exported via `next.config.ts`). This should be verified — it may be correctly wired via a re-export not visible in this audit, but if not, the cookie-presence redirect may not be running at all. |
| 10 | **`cn.ts` utility is imported but Tailwind dependency unclear** | The `theme-toggle.tsx` uses `cn()` from `@/lib/cn.ts` which wraps `clsx` + `twMerge`. The project appears to use Tailwind CSS classes despite no explicit `tailwind.config` being visible in the `src/` listing. This works because `globals.css` imports Tailwind's layers, but should be verified. |

---

*End of report.*
