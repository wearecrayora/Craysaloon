'use client';

import { useMemo, useState, useTransition } from 'react';
import { logWhatsappAction } from './client-actions';
import { WA_LABELS, WA_TEMPLATES, waLink, waMessage, type WaFacts, type WaLang, type WaTemplate } from '@/lib/whatsapp';

/** The WhatsApp mark, drawn - no external image, no brand colour on surfaces. */
export function WaIcon({ size = 16 }: { size?: number }) {
  return (
    <svg width={size} height={size} viewBox="0 0 24 24" aria-hidden fill="currentColor">
      <path d="M12 2a10 10 0 00-8.6 15.1L2 22l5-1.3A10 10 0 1012 2zm0 18.2a8.2 8.2 0 01-4.2-1.2l-.3-.2-3 .8.8-2.9-.2-.3A8.2 8.2 0 1112 20.2zm4.5-6.1c-.2-.1-1.5-.7-1.7-.8-.2-.1-.4-.1-.6.1l-.8 1c-.1.2-.3.2-.5.1a6.7 6.7 0 01-3.3-2.9c-.2-.4.2-.4.7-1.3.1-.2 0-.3 0-.4l-.8-1.8c-.2-.5-.4-.4-.6-.4h-.5a1 1 0 00-.7.3 3 3 0 00-.9 2.2 5.2 5.2 0 001.1 2.7 11.8 11.8 0 004.5 4c1.7.7 2.3.8 3.2.6a2.7 2.7 0 001.8-1.3 2.2 2.2 0 00.2-1.3c-.1-.1-.3-.2-.5-.3z" />
    </svg>
  );
}

/** One tap: the chat opens with this message already written, and the console notes it. */
export function WaButton({
  salonId,
  phone,
  template,
  facts,
  label,
  lang = 'en',
  small,
}: {
  salonId: string;
  phone: string | null;
  template: WaTemplate;
  facts: WaFacts;
  label?: string;
  lang?: WaLang;
  small?: boolean;
}) {
  const [, start] = useTransition();
  const href = waLink(phone, waMessage(template, facts, lang));
  if (!href) return <span className="hint">No WhatsApp number</span>;
  return (
    <a
      className={small ? 'wa-btn small' : 'wa-btn'}
      href={href}
      target="_blank"
      rel="noopener noreferrer"
      onClick={() => start(() => logWhatsappAction(salonId, template))}
    >
      <WaIcon size={small ? 14 : 16} />
      {label ?? WA_LABELS[template]}
    </a>
  );
}

/** Choose the message, read it, change a word if needed, then open WhatsApp. */
export function WaComposer({
  salonId,
  phone,
  facts,
  initial = 'renewal_due',
  templates = [...WA_TEMPLATES],
}: {
  salonId: string;
  phone: string | null;
  facts: WaFacts;
  initial?: WaTemplate;
  templates?: WaTemplate[];
}) {
  const [template, setTemplate] = useState<WaTemplate>(initial);
  const [lang, setLang] = useState<WaLang>('en');
  const drafted = useMemo(() => waMessage(template, facts, lang), [template, facts, lang]);
  const [text, setText] = useState<string | null>(null);
  const [, start] = useTransition();
  const body = text ?? drafted;
  const href = waLink(phone, body);

  return (
    <div className="wa-composer">
      <div className="row">
        <div>
          <label htmlFor={`wa-t-${salonId}`}>Message</label>
          <select
            id={`wa-t-${salonId}`}
            value={template}
            onChange={(e) => {
              setTemplate(e.target.value as WaTemplate);
              setText(null);
            }}
          >
            {templates.map((t) => (
              <option key={t} value={t}>
                {WA_LABELS[t]}
              </option>
            ))}
          </select>
        </div>
        <div>
          <label htmlFor={`wa-l-${salonId}`}>Language</label>
          <select
            id={`wa-l-${salonId}`}
            value={lang}
            onChange={(e) => {
              setLang(e.target.value as WaLang);
              setText(null);
            }}
          >
            <option value="en">English</option>
            <option value="hinglish">Hinglish</option>
          </select>
        </div>
      </div>
      <label htmlFor={`wa-b-${salonId}`}>What they will read (you can edit it)</label>
      <textarea id={`wa-b-${salonId}`} rows={9} value={body} onChange={(e) => setText(e.target.value)} />
      <div className="actions">
        {href ? (
          <a
            className="wa-btn"
            href={href}
            target="_blank"
            rel="noopener noreferrer"
            onClick={() => start(() => logWhatsappAction(salonId, template))}
          >
            <WaIcon /> Open in WhatsApp
          </a>
        ) : (
          <span className="hint">The owner has no valid mobile number on file.</span>
        )}
        <button type="button" className="secondary" onClick={() => navigator.clipboard?.writeText(body)}>
          Copy text
        </button>
      </div>
    </div>
  );
}
