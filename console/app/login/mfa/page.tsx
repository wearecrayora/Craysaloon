import { MfaFlow } from './flow';

export const dynamic = 'force-dynamic';

export default async function Page({
  searchParams,
}: {
  searchParams: Promise<{ again?: string }>;
}) {
  const { again } = await searchParams;
  return (
    <main className="wrap" style={{ maxWidth: 420, paddingTop: 80 }}>
      <h1>Two-factor</h1>
      {again ? (
        <p className="hint">
          Your last authenticator code was more than 12 hours ago. Enter a fresh one to carry
          on - the console asks again every 12 hours, so a session left open on a lost or shared
          computer stops working on its own.
        </p>
      ) : (
        <p className="hint">
          Operator accounts require a second factor. A password alone leaves the session at
          a lower level of trust, and the console does nothing at that level. This step cannot be
          skipped.
        </p>
      )}
      <div className="card">
        <MfaFlow />
      </div>
    </main>
  );
}
