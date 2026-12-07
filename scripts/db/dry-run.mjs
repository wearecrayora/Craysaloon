// Runs a migration file inside a transaction that is ALWAYS rolled back, to
// find its errors without touching the shared database:
//   node scripts/db/dry-run.mjs supabase/migrations/0131_x.sql
import postgres from 'postgres';
import { readFile } from 'node:fs/promises';
import { requireDatabaseUrl, connect } from './env.mjs';

const sql = connect(postgres, await requireDatabaseUrl());
const text = await readFile(process.argv[2], 'utf8');
try {
  await sql.begin(async (tx) => {
    await tx.unsafe(text);
    if (process.argv[3]) console.log(await tx.unsafe(process.argv[3]));
    throw new Error('__rollback__');
  });
} catch (e) {
  if (e.message === '__rollback__') console.log('OK - applied cleanly, rolled back');
  else {
    console.error('FAILED:', e.message, e.position ? `at ${e.position}` : '', e.where ?? '');
    process.exitCode = 1;
  }
} finally {
  await sql.end({ timeout: 5 });
}
