"use client";

import Link from "next/link";
import { usePathname } from "next/navigation";

interface NavLinkProps {
  href: string;
  children: React.ReactNode;
  className: string;
  activeClassName: string;
}

export function NavLink({
  href,
  children,
  className,
  activeClassName,
}: NavLinkProps) {
  const pathname = usePathname();

  // For the dashboard root (e.g. "/ar/dashboard"), use exact match only
  // so it doesn't highlight on every sub-route.
  // For nested routes (e.g. "/ar/dashboard/users"), use prefix match
  // so it stays active with query params or deeper paths.
  const isDashboardRoot = /^\/[^/]+\/dashboard$/.test(href);
  const isActive = isDashboardRoot
    ? pathname === href
    : pathname === href || pathname.startsWith(href + "/");

  return (
    <Link href={href} className={isActive ? activeClassName : className}>
      {children}
    </Link>
  );
}
