'use client';

import Link from 'next/link';
import { useEffect, useState } from 'react';

/**
 * The console on a phone: the sidebar becomes a drawer behind a Menu button,
 * and the few places an operator goes most sit in a dock under the thumb.
 * On a wide screen none of this shows - the sidebar is simply there.
 *
 * The drawer closes on any link inside it (a navigation), on Escape and on the
 * backdrop. It is plain state: no router hooks, nothing that can go stale.
 */
export function MobileNav({
  dock,
  active,
  children,
}: {
  dock: { key: string; href: string; label: string; icon: React.ReactNode }[];
  active: string;
  children: React.ReactNode;
}) {
  const [open, setOpen] = useState(false);

  useEffect(() => {
    if (!open) return;
    const onKey = (e: KeyboardEvent) => e.key === 'Escape' && setOpen(false);
    document.addEventListener('keydown', onKey);
    document.body.style.overflow = 'hidden';
    return () => {
      document.removeEventListener('keydown', onKey);
      document.body.style.overflow = '';
    };
  }, [open]);

  return (
    <>
      <div
        className={open ? 'side-wrap open' : 'side-wrap'}
        onClick={(e) => {
          // A tap on a link inside the drawer is a navigation: close it.
          if ((e.target as HTMLElement).closest('a')) setOpen(false);
        }}
      >
        {children}
      </div>
      {open && <div className="side-back" onClick={() => setOpen(false)} aria-hidden />}
      <nav className="dock" aria-label="Quick">
        {dock.map((d) => (
          <Link
            key={d.key}
            href={d.href}
            className={d.key === active ? 'on' : undefined}
            aria-current={d.key === active ? 'page' : undefined}
          >
            {d.icon}
            <span>{d.label}</span>
          </Link>
        ))}
        <button
          type="button"
          className={open ? 'on' : undefined}
          aria-expanded={open}
          aria-controls="console-side"
          onClick={() => setOpen((o) => !o)}
        >
          <svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor"
               strokeWidth="1.8" strokeLinecap="round" aria-hidden>
            <path d={open ? 'M6 6l12 12M18 6L6 18' : 'M4 7h16M4 12h16M4 17h16'} />
          </svg>
          <span>{open ? 'Close' : 'Menu'}</span>
        </button>
      </nav>
    </>
  );
}
