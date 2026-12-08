'use client';

import { useState } from 'react';

/** A value shown in full, with a Copy button: the webhook address. */
export function CopyText({ value }: { value: string }) {
  const [copied, setCopied] = useState(false);
  return (
    <div style={{ display: 'flex', gap: 10, alignItems: 'stretch', flexWrap: 'wrap' }}>
      <code
        style={{
          flex: '1 1 320px',
          fontSize: 13,
          wordBreak: 'break-all',
          background: 'var(--bg-soft)',
          padding: 12,
          borderRadius: 6,
        }}
      >
        {value}
      </code>
      <button
        type="button"
        onClick={async () => {
          try {
            await navigator.clipboard.writeText(value);
            setCopied(true);
            setTimeout(() => setCopied(false), 2000);
          } catch {
            // Clipboard refused (not a secure context): the address is on screen to copy by hand.
          }
        }}
      >
        {copied ? 'Copied' : 'Copy'}
      </button>
    </div>
  );
}
