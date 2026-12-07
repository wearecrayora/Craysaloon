import Link from 'next/link';
import type { Attention, ClientRow } from '@/lib/attention';
import type { WaFacts } from '@/lib/whatsapp';
import { WaButton } from './wa';

export function factsFor(c: ClientRow): WaFacts {
  return {
    ownerName: c.owner_name,
    salonName: c.display_name,
    joinCode: c.join_code,
    plan: c.plan,
    amountPaise: c.monthly_price_paise,
    renewsAt: c.renews_at,
    payUrl: c.open_link,
  };
}

/** One reminder: it glows red or yellow, says what is wrong, and offers the fix. */
export function AttentionCard({ c, a }: { c: ClientRow; a: Attention }) {
  return (
    <div className={`attn ${a.level}`} role="status">
      <div className="attn-dot" aria-hidden />
      <div className="attn-body">
        <div className="attn-title">
          <Link href={`/salon/${c.id}/client`}>{c.display_name}</Link> · {a.title}
        </div>
        <div className="attn-detail">{a.detail}</div>
      </div>
      <div className="attn-act">
        {a.whatsapp && <WaButton small salonId={c.id} phone={c.owner_phone} template={a.whatsapp} facts={factsFor(c)} />}
        {a.href && (
          <Link className="attn-link" href={a.href}>
            Open
          </Link>
        )}
      </div>
    </div>
  );
}

export function AttentionBoard({ items }: { items: { c: ClientRow; a: Attention }[] }) {
  if (items.length === 0) {
    return <div className="notice">Nothing needs you right now. Every client is paid up and checked.</div>;
  }
  const red = items.filter((i) => i.a.level === 'red');
  const yellow = items.filter((i) => i.a.level === 'yellow');
  return (
    <div className="attn-board">
      {red.length > 0 && (
        <>
          <div className="attn-head red">Act now · {red.length}</div>
          {red.map((i) => (
            <AttentionCard key={`${i.c.id}-${i.a.key}`} c={i.c} a={i.a} />
          ))}
        </>
      )}
      {yellow.length > 0 && (
        <>
          <div className="attn-head yellow">Coming up · {yellow.length}</div>
          {yellow.map((i) => (
            <AttentionCard key={`${i.c.id}-${i.a.key}`} c={i.c} a={i.a} />
          ))}
        </>
      )}
    </div>
  );
}
