/**
 * Firestore Migration: Chat conversations from shared to per-staff threads.
 *
 * Migrates existing shared conversations (one per patient) into
 * per-staff threads (one per patient-staff pair).
 *
 * Requires `firebase/functions/scripts/serviceAccount.json` (same key as seed).
 *
 * Usage (from firebase/functions):
 *   npx ts-node scripts/migrate_chat_to_per_staff.ts --dry-run
 *   npx ts-node scripts/migrate_chat_to_per_staff.ts --execute
 */
import { cert, initializeApp } from 'firebase-admin/app';
import {
  getFirestore,
  type DocumentReference,
} from 'firebase-admin/firestore';
import * as fs from 'fs';
import * as path from 'path';

const args = process.argv.slice(2);
const DRY_RUN = args.includes('--dry-run') || !args.includes('--execute');
const DEFAULT_STAFF_ID = 'clinic';

const serviceAccountPath = path.resolve(__dirname, 'serviceAccount.json');
if (!fs.existsSync(serviceAccountPath)) {
  console.error(
    '[migrate] Missing serviceAccount.json. Download a service-account key from' +
      ' Firebase Console → Project settings → Service accounts and save it as' +
      ' firebase/functions/scripts/serviceAccount.json',
  );
  process.exit(1);
}

initializeApp({ credential: cert(serviceAccountPath) });

const db = getFirestore();

interface ConversationData {
  patientId: string;
  staffId?: string;
  participantIds: string[];
  peer?: Record<string, unknown>;
  patient?: Record<string, unknown>;
  unread?: Record<string, number>;
  lastMessage?: string;
  lastMessageAt?: FirebaseFirestore.Timestamp;
  createdAt?: FirebaseFirestore.Timestamp;
  [key: string]: unknown;
}

interface MessageData {
  senderId: string;
  text: string;
  sentAt: FirebaseFirestore.Timestamp;
  [key: string]: unknown;
}

function generateNewId(patientId: string, staffId: string): string {
  return `conv-${patientId}-${staffId}`;
}

async function migrateConversation(
  convId: string,
  convData: ConversationData,
): Promise<void> {
  const patientId = convData.patientId;
  if (!patientId) {
    console.log(`  [SKIP] ${convId}: no patientId`);
    return;
  }

  const staffId = convData.staffId || DEFAULT_STAFF_ID;
  const newId = generateNewId(patientId, staffId);

  if (newId === convId) {
    // Already has correct ID pattern — just ensure staffId field exists
    if (!convData.staffId) {
      console.log(`  [UPDATE] ${convId}: adding staffId=${staffId}`);
      if (!DRY_RUN) {
        await db.collection('conversations').doc(convId).update({
          staffId: staffId,
          participantIds: [patientId, staffId],
        });
      }
    } else {
      console.log(`  [OK] ${convId}: already migrated`);
    }
    return;
  }

  // Need to create a new conversation doc with the correct ID
  console.log(`  [MIGRATE] ${convId} -> ${newId}`);

  if (DRY_RUN) {
    console.log(`    (dry run — skipping write)`);
    return;
  }

  // Check if new doc already exists
  const newDoc = await db.collection('conversations').doc(newId).get();
  if (newDoc.exists) {
    console.log(`    [SKIP] ${newId} already exists`);
    return;
  }

  // Create new conversation doc
  const now = FirebaseFirestore.Timestamp.now();
  const newData: Record<string, unknown> = {
    participantIds: [patientId, staffId],
    patientId: patientId,
    staffId: staffId,
    peer: convData.peer || {
      id: staffId,
      name: 'Clinic',
      initials: 'CL',
      type: 'midwife',
      online: true,
    },
    patient: convData.patient || {
      id: patientId,
      name: 'Patient',
      initials: 'P',
      type: 'patient',
      online: false,
    },
    unread: { [patientId]: 0, [staffId]: 0 },
    lastMessage: convData.lastMessage || '',
    lastMessageAt: convData.lastMessageAt || now,
    createdAt: convData.createdAt || now,
  };

  await db.collection('conversations').doc(newId).set(newData);

  // Copy all messages from old conversation
  const messagesSnap = await db
    .collection('conversations')
    .doc(convId)
    .collection('messages')
    .orderBy('sentAt')
    .get();

  console.log(`    Copying ${messagesSnap.size} messages...`);

  let batch = db.batch();
  let batchCount = 0;

  for (const msgDoc of messagesSnap.docs) {
    const msgData = msgDoc.data() as MessageData;
    const newMsgRef: DocumentReference = db
      .collection('conversations')
      .doc(newId)
      .collection('messages')
      .doc(msgDoc.id);

    batch.set(newMsgRef, {
      senderId: msgData.senderId,
      text: msgData.text,
      sentAt: msgData.sentAt,
    });

    batchCount++;
    if (batchCount % 500 === 0) {
      await batch.commit();
      console.log(`    Committed batch of ${batchCount} messages`);
      batch = db.batch();
    }
  }

  if (batchCount % 500 !== 0) {
    await batch.commit();
  }

  console.log(`    Done: copied ${batchCount} messages`);
}

async function main(): Promise<void> {
  console.log(`=== Chat Migration: Shared -> Per-Staff Threads ===`);
  console.log(`Mode: ${DRY_RUN ? 'DRY RUN (use --execute to write)' : 'LIVE'}`);
  console.log();

  // Get all conversations
  const convsSnap = await db.collection('conversations').get();
  console.log(`Found ${convsSnap.size} conversations to process`);
  console.log();

  for (const convDoc of convsSnap.docs) {
    await migrateConversation(convDoc.id, convDoc.data() as ConversationData);
  }

  console.log();
  console.log('=== Migration complete ===');

  if (DRY_RUN) {
    console.log();
    console.log('This was a dry run. To execute for real, run:');
    console.log('  npx ts-node scripts/migrate_chat_to_per_staff.ts --execute');
  }
}

main().catch((err) => {
  console.error('Migration failed:', err);
  process.exit(1);
});
