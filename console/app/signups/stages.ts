import type { SignupStage } from '@/server/admin-db';

/** How each stage of a website application reads in the console (0124). */
export const STAGE_LABEL: Record<SignupStage, string> = {
  account: 'Account only',
  plan: 'Chose a plan',
  wizard: 'Filling in',
  ready: 'Filled in, not paid',
  checkout: 'At payment',
  paid: 'Paid - not created',
  review: 'Paid - review',
  live: 'Live',
};
