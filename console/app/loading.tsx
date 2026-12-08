import { PageSkeleton } from './bones';

/** Every console page, while it loads: its own shape, from boneyard (app/bones.tsx). */
export default function Loading() {
  return <PageSkeleton />;
}
