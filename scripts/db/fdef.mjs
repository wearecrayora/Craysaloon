// Prints the LIVE definition of one function: node scripts/db/fdef.mjs 'app.f(uuid)'
import postgres from 'postgres';
import { requireDatabaseUrl, connect } from './env.mjs';
const sql = connect(postgres, await requireDatabaseUrl());
try {
  const [r] = await sql.unsafe(`select pg_get_functiondef($1::regprocedure) d`, [process.argv[2]]);
  console.log(r.d);
} finally {
  await sql.end({ timeout: 5 });
}
