'use client';

import { useActionState, useState } from 'react';
import {
  messagingIdentityAction,
  whatsappTemplateAction,
  type ActionState,
} from '@/app/actions';
import type { IntegrationRow, MessageKey, WhatsappTemplateRow } from '@/server/admin-db';
import { ActionForm } from '@/app/action-form';

const empty: ActionState = {};

/** booking_confirmed -> "Booking confirmed". */
const human = (key: string) => {
  const t = key.replace(/_/g, ' ');
  return t.charAt(0).toUpperCase() + t.slice(1);
};

/** The values a message fills in, salon first, as the database lists them. */
const valuesOf = (k: MessageKey | undefined) =>
  k ? ['salon', ...k.placeholders.filter((p) => p !== 'salon')] : [];

const LOCALE: Record<string, string> = { en: 'English', hi: 'Hindi', hi_Latn: 'Hinglish' };

/**
 * The paid reminder channels (0102). Push is free and always tried first; these
 * would decide what happens when a push is not seen. Both send from the salon's
 * OWN Message Central account, at the salon's cost. Switched off for every
 * salon (0108), so the page folds this away. Only Crayora sets it (RULES 8.12).
 */
export function MessagingForm({
  salonId,
  messageCentral,
  whatsapp,
  keys,
  templates,
}: {
  salonId: string;
  messageCentral: IntegrationRow | undefined;
  whatsapp: IntegrationRow | undefined;
  keys: MessageKey[];
  templates: WhatsappTemplateRow[];
}) {
  const [state, save, saving] = useActionState(messagingIdentityAction, empty);
  const [tState, saveTemplate, savingTemplate] = useActionState(whatsappTemplateAction, empty);
  const [picked, setPicked] = useState(keys[0]?.template_key ?? '');
  const mcReady = messageCentral?.has_secret && messageCentral.status !== 'failing';
  const pickedKey = keys.find((k) => k.template_key === picked);
  const values = valuesOf(pickedKey);

  return (
    <>
      <ActionForm action={save} resetOn={state} className="card">
        <input type="hidden" name="salonId" value={salonId} />
        <h2 style={{ marginTop: 0 }}>Sender details</h2>
        <p className="hint" style={{ marginTop: 0 }}>
          When a push is not seen, a reminder would go by WhatsApp first (cheaper), then SMS, from
          the salon&rsquo;s own Message Central account and at the salon&rsquo;s cost. Leave a field
          empty to skip that channel.
        </p>
        {!mcReady && (
          <div className="notice">
            Save a working Message Central account above first. Without it, neither SMS nor
            WhatsApp can send.
          </div>
        )}
        {state.error && <div className="error">{state.error}</div>}
        {state.ok && <div className="success">{state.ok}</div>}
        <div className="row">
          <div>
            <label htmlFor="smsSenderId">SMS sender ID</label>
            <input
              id="smsSenderId"
              name="smsSenderId"
              defaultValue={messageCentral?.sender_id ?? ''}
              placeholder="From Message Central. Empty means no SMS"
              autoComplete="off"
              spellCheck={false}
            />
          </div>
          <div>
            <label htmlFor="whatsappNumber">WhatsApp Business number</label>
            <input
              id="whatsappNumber"
              name="whatsappNumber"
              defaultValue={whatsapp?.sender_id ?? ''}
              placeholder="With country code, e.g. 919812345678"
              inputMode="numeric"
              autoComplete="off"
            />
          </div>
        </div>
        <label htmlFor="whatsappStatus">WhatsApp message approval (by Meta)</label>
        <select
          id="whatsappStatus"
          name="whatsappStatus"
          defaultValue={whatsapp?.whatsapp_template_status ?? 'not_started'}
        >
          <option value="not_started">Not started: WhatsApp is not used</option>
          <option value="pending">Waiting for approval: WhatsApp is not used yet</option>
          <option value="approved">Approved: WhatsApp is used</option>
          <option value="rejected">Rejected: WhatsApp is not used</option>
        </select>
        <div className="actions">
          <button disabled={saving}>{saving ? 'Saving…' : 'Save sender details'}</button>
        </div>
      </ActionForm>

      <ActionForm action={saveTemplate} className="card">
        <input type="hidden" name="salonId" value={salonId} />
        <h2 style={{ marginTop: 0 }}>WhatsApp message templates</h2>
        <p className="hint" style={{ marginTop: 0 }}>
          WhatsApp only sends messages that Meta has approved. Create each one in the
          salon&rsquo;s Message Central dashboard, then link it here: pick the message, type the
          template name exactly as Message Central shows it, and list the values in the order the
          template uses them. If there is no template in the customer&rsquo;s language, the
          English one is used. To remove a link, save with the name empty.
        </p>
        {tState.error && <div className="error">{tState.error}</div>}
        {tState.ok && <div className="success">{tState.ok}</div>}
        <div className="row">
          <div>
            <label htmlFor="templateKey">Message</label>
            <select
              id="templateKey"
              name="templateKey"
              required
              value={picked}
              onChange={(e) => setPicked(e.target.value)}
            >
              {keys.map((k) => (
                <option key={k.template_key} value={k.template_key}>
                  {human(k.template_key)}
                </option>
              ))}
            </select>
            {values.length > 0 && (
              <p className="hint" style={{ margin: '4px 0 0' }}>
                Values this message can use: {values.join(', ')}
              </p>
            )}
          </div>
          <div>
            <label htmlFor="locale">Customer language</label>
            <select id="locale" name="locale" defaultValue="en">
              <option value="en">English</option>
              <option value="hi">Hindi</option>
              <option value="hi_Latn">Hinglish</option>
            </select>
          </div>
        </div>
        <div className="row">
          <div>
            <label htmlFor="templateName">Template name in Message Central</label>
            <input
              id="templateName"
              name="templateName"
              placeholder={picked ? `e.g. ${picked}_v1` : 'e.g. birthday_offer_v1'}
              spellCheck={false}
            />
          </div>
          <div>
            <label htmlFor="lang">Template language code</label>
            <input id="lang" name="lang" placeholder="en, en_US or hi" spellCheck={false} />
          </div>
        </div>
        <label htmlFor="variables">Values, in the template&rsquo;s order</label>
        <input
          id="variables"
          name="variables"
          placeholder={values.length ? `e.g. ${values.slice(0, 3).join(', ')}` : 'e.g. salon'}
          spellCheck={false}
        />
        <div className="actions">
          <button disabled={savingTemplate}>{savingTemplate ? 'Saving…' : 'Save template'}</button>
        </div>

        {templates.length > 0 && (
          <table style={{ marginTop: 16, width: '100%' }}>
            <thead>
              <tr>
                <th align="left">Message</th>
                <th align="left">Language</th>
                <th align="left">Template</th>
                <th align="left">Values</th>
              </tr>
            </thead>
            <tbody>
              {templates.map((t) => (
                <tr key={`${t.template_key}:${t.locale}`}>
                  <td>{human(t.template_key)}</td>
                  <td>{LOCALE[t.locale] ?? t.locale}</td>
                  <td style={{ fontFamily: 'ui-monospace, monospace' }}>
                    {t.template_name}
                    {t.lang ? ` (${t.lang})` : ''}
                  </td>
                  <td>{t.variables.join(', ') || 'None'}</td>
                </tr>
              ))}
            </tbody>
          </table>
        )}
      </ActionForm>
    </>
  );
}
