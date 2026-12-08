'use client';

/**
 * Skeleton loading for every console page, with boneyard (boneyard-js, MIT).
 *
 * Boneyard draws a skeleton from "bones": the boxes of a real, rendered page.
 * Its build-time capture visits pages in a headless browser, which cannot get
 * past Cloudflare Access and the operator's two-factor login. So the console
 * captures in the operator's own browser instead:
 *
 *  - <BoneFrame> is the shell around every page. Once a page has rendered it
 *    snapshots it (boneyard's snapshotBones) and keeps the result in
 *    localStorage, keyed by the route with ids taken out (/salon/:id/billing).
 *    Boxes and sizes only: no text, no numbers, nothing a person typed.
 *  - <PageSkeleton> is app/loading.tsx. While the next page loads it replays
 *    that page's bones through boneyard's <Skeleton>. A page not seen yet in
 *    this browser gets a generic frame (sidebar, title, cards).
 *
 * The bones are static: DESIGN.md §7.4, skeletons do not shimmer (or pulse).
 */

import { useEffect, useLayoutEffect, useRef, useState, type ReactNode } from 'react';
import { usePathname } from 'next/navigation';
import { snapshotBones } from 'boneyard-js';
import { Skeleton } from 'boneyard-js/react';
import type { ResponsiveBones, SkeletonResult } from 'boneyard-js';

const STORE = 'cray-bones:v1:';
/** The console's one layout switch (globals.css): sidebar above it, dock below. */
const WIDE = 900;
const BONE = 'rgba(10, 20, 48, 0.07)';

const ID = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

/** /salon/59592c7f-.../billing -> /salon/:id/billing */
export function routeKey(path: string): string {
  return (
    path
      .split('?')[0]!
      .split('/')
      .map((s) => (ID.test(s) || /^\d+$/.test(s) ? ':id' : s))
      .join('/') || '/'
  );
}

const bucket = (w: number) => (w >= WIDE ? WIDE : 0);

function read(key: string): ResponsiveBones | undefined {
  try {
    const raw = localStorage.getItem(STORE + key);
    if (!raw) return undefined;
    const map = JSON.parse(raw) as Record<string, SkeletonResult>;
    return Object.keys(map).length ? { breakpoints: map } : undefined;
  } catch {
    return undefined;
  }
}

function write(key: string, w: number, bones: SkeletonResult) {
  try {
    const raw = localStorage.getItem(STORE + key);
    const map = raw ? (JSON.parse(raw) as Record<string, SkeletonResult>) : {};
    map[bucket(w)] = bones;
    localStorage.setItem(STORE + key, JSON.stringify(map));
  } catch {
    // Storage full or blocked: the generic frame is shown instead. Nothing breaks.
  }
}

/** The shell, measured once the page in it has rendered. */
export function BoneFrame({ className, children }: { className: string; children: ReactNode }) {
  const ref = useRef<HTMLDivElement>(null);
  const path = usePathname();
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    let cancelled = false;
    const take = () => {
      if (cancelled || !ref.current) return;
      try {
        const bones = snapshotBones(ref.current, routeKey(path), {
          excludeSelectors: ['[data-no-bones]', 'svg', 'script', 'style'],
        });
        if (bones.bones.length) write(routeKey(path), window.innerWidth, bones);
      } catch {
        // A snapshot that fails costs the next visit its exact skeleton, nothing more.
      }
    };
    // After fonts and a frame, so the boxes are the final ones.
    const t = window.setTimeout(() => {
      if (document.fonts?.ready) document.fonts.ready.then(() => requestAnimationFrame(take));
      else requestAnimationFrame(take);
    }, 300);
    return () => {
      cancelled = true;
      window.clearTimeout(t);
    };
  }, [path]);
  return (
    <div ref={ref} className={className}>
      {children}
    </div>
  );
}

/** A generic frame for a page this browser has not seen yet. */
function genericBones(width: number): ResponsiveBones {
  const wide = width >= WIDE;
  const h = 900;
  const pct = (px: number) => (px / width) * 100;
  const side = wide ? 248 : 0;
  const left = side + 32;
  const col = width - left - 32;
  const bones: SkeletonResult['bones'] = [];
  if (wide) {
    bones.push({ x: pct(20), y: 24, w: pct(180), h: 32, r: 10 });
    for (let i = 0; i < 9; i++) bones.push({ x: pct(20), y: 90 + i * 40, w: pct(170 - (i % 3) * 30), h: 16, r: 6 });
  }
  bones.push({ x: pct(left), y: 32, w: pct(Math.min(360, col * 0.6)), h: 30, r: 8 });
  bones.push({ x: pct(left), y: 78, w: pct(Math.min(620, col)), h: 14, r: 6 });
  bones.push({ x: pct(left), y: 100, w: pct(Math.min(480, col * 0.8)), h: 14, r: 6 });
  for (let i = 0; i < 3; i++) bones.push({ x: pct(left), y: 140 + i * 170, w: pct(col), h: 150, r: 14 });
  return { breakpoints: { [bucket(width)]: { name: 'generic', viewportWidth: width, width, height: h, bones } } } as ResponsiveBones;
}

/** app/loading.tsx: the page about to appear, as boxes. */
export function PageSkeleton() {
  const path = usePathname();
  const [bones, setBones] = useState<ResponsiveBones | null>(null);
  useLayoutEffect(() => {
    setBones(read(routeKey(path)) ?? genericBones(window.innerWidth));
  }, [path]);
  return (
    <div role="status" aria-label="Loading" style={{ minHeight: '100vh' }}>
      {bones && (
        <Skeleton loading name={routeKey(path)} initialBones={bones} animate="solid" color={BONE} select="viewport">
          {null}
        </Skeleton>
      )}
    </div>
  );
}
