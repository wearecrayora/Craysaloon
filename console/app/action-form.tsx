'use client';

import { startTransition, useEffect, useRef, type FormHTMLAttributes, type ReactNode } from 'react';

/**
 * A form whose action is a server action, WITHOUT React's automatic reset.
 *
 * React 19 resets a <form action={...}> once the action finishes - on success
 * AND on failure. Found clicking through the console on 12 Dec 2026:
 *
 *  - a refused save wiped everything the operator had typed (New salon: one
 *    wrong mobile number and the whole form was blank again), and
 *  - a checkbox went back to how it was when the page loaded, so a saved tick
 *    showed as unticked until a reload.
 *
 * Here the form submits itself inside a transition, so nothing is reset by
 * React. `resetOn` puts back the old behaviour for the case where it was right:
 * pass the action's state and the form clears after each result that has `ok`
 * (an "Add" form ready for the next one), never after an error. Leave it out
 * where the form holds controlled inputs (a reset would put the DOM out of step
 * with React's state) or where the typed value should stay (a lookup).
 */
export function ActionForm({
  action,
  resetOn,
  children,
  ...rest
}: Omit<FormHTMLAttributes<HTMLFormElement>, 'action' | 'onSubmit'> & {
  action: (data: FormData) => void;
  resetOn?: { ok?: unknown };
  children: ReactNode;
}) {
  const ref = useRef<HTMLFormElement>(null);

  // Keyed on the state object, not its message: two "Saved." in a row are two
  // results, and each clears the form.
  useEffect(() => {
    if (resetOn?.ok) ref.current?.reset();
  }, [resetOn]);

  return (
    <form
      ref={ref}
      {...rest}
      // Still given to the form, for the moment BEFORE hydration: React then
      // renders it as a real POST to the server action, as a plain
      // <form action> always did. Without it a click that lands before the
      // page hydrates is a native GET to the page itself, with every field -
      // a payment key included - in the URL (found 12 Dec 2026, QR pack).
      // After hydration onSubmit below prevents the default, and React then
      // neither runs this action itself nor resets the form.
      action={action}
      onSubmit={(e) => {
        e.preventDefault();
        const submitter = (e.nativeEvent as SubmitEvent).submitter;
        const data = new FormData(e.currentTarget, submitter);
        startTransition(() => action(data));
      }}
    >
      {children}
    </form>
  );
}
