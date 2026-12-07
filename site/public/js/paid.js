// Where a Crayora payment link sends the owner back (0131).
//
// This page decides NOTHING. Razorpay adds its own words to the address, and
// anyone can type those, so they only choose which message to show. The
// payment is recorded by our server when Razorpay itself tells it (the
// webhook), and the invoice is emailed from there.

import { SUPPORT_EMAIL } from './config.js';

const q = new URLSearchParams(location.search);
const status = q.get('razorpay_payment_link_status');
const box = document.getElementById('box');
const art = document.getElementById('art');

if (status === 'paid') {
  art.src = '/img/i8/confetti.webp';
  box.innerHTML = `<h1>Thank you, payment received</h1>
    <p class="sub">Razorpay has your payment. We confirm it with them, extend your plan and email your invoice, usually within a few minutes.</p>
    <p class="sub">Nothing else to do. If the invoice has not arrived in an hour, write to <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a>.</p>
    <a class="btn" href="/account">Open your dashboard</a>`;
} else {
  box.innerHTML = `<h1>The payment did not finish</h1>
    <p class="sub">No money was taken for this attempt. You can open the same payment link again from your email or WhatsApp and try once more.</p>
    <p class="sub">If money left your account, the bank returns it automatically in 5 to 7 working days. Questions? <a href="mailto:${SUPPORT_EMAIL}">${SUPPORT_EMAIL}</a></p>`;
}
