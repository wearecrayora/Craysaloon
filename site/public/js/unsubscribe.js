// One click, no login: the link's token is the proof (0124). A button rather
  // than doing it on load, so a mail scanner that opens links stops nothing.
  import { api } from './session.js';
  const t = new URLSearchParams(location.search).get('t') || '';
  const box = document.getElementById('box');
  document.getElementById('stop').addEventListener('click', async (ev) => {
    ev.target.disabled = true;
    const r = await api('unsubscribe', { t });
    box.innerHTML = r.ok
      ? '<h1>Done</h1><p class="sub">You won’t get any more reminder emails from us about your application. Emails about a salon you’ve paid for still come, because they’re about your account.</p><a class="btn" href="/account">Open your dashboard</a>'
      : '<h1>That link didn’t work</h1><p class="sub">It may be incomplete. Write to <a href="mailto:crayoratech@gmail.com">crayoratech@gmail.com</a> and we’ll stop the emails for you.</p>';
  });
