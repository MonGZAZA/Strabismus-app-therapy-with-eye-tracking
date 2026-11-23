import { db, nowTs } from "../firebase.js";
import {
  collection,
  doc,
  getDoc,
  getDocs,
  addDoc,
  orderBy,
  query,
  limit,
  onSnapshot,
} from "firebase/firestore";

const tsToIso = (t) =>
  t && typeof t.toDate === "function" ? t.toDate().toISOString() : (t ?? null);

function normalizeSession(snap) {
  const d = snap.data({ serverTimestamps: "estimate" }) || {};
  const metricType =
    d.metricType ??
    (d.accuracy != null
      ? "accuracy"
      : d.score != null
        ? "score"
        : d.durationSec != null || d.durationMin != null || d.duration != null
          ? "duration"
          : "unknown");

  let accuracy = null;
  if (d.accuracy != null && Number.isFinite(Number(d.accuracy))) {
    accuracy = Number(d.accuracy);
  } else if (
    !d.metricType &&
    d.score != null &&
    Number.isFinite(Number(d.score)) &&
    Number(d.score) <= 100
  ) {
    accuracy = Number(d.score);
  }

  const score =
    d.score != null && Number.isFinite(Number(d.score)) ? Number(d.score) : null;

  const durationSec =
    d.durationSec != null && Number.isFinite(Number(d.durationSec))
      ? Number(d.durationSec)
      : d.durationMin != null && Number.isFinite(Number(d.durationMin))
        ? Number(d.durationMin) * 60
        : d.duration != null && Number.isFinite(Number(d.duration))
          ? Number(d.duration) * 60
          : null;

  const durationMin =
    d.durationMin ?? d.duration ?? (durationSec != null ? durationSec / 60 : 0);

  return {
    id: snap.id,
    endedAt: tsToIso(d.endedAt),
    durationSec,
    durationMin,
    exercise: d.exercise ?? "",
    metricType,
    score,
    accuracy,
    status: d.status ?? "completed",
  };
}

function normalizeNote(snap) {
  const d = snap.data({ serverTimestamps: "estimate" }) || {};
  return {
    id: snap.id,
    text: d.text ?? "",
    status: d.status ?? "sent",
    sentAt: tsToIso(d.sentAt),
  };
}

export async function getPatient(patientId) {
  const snap = await getDoc(doc(db, "patients", patientId));
  if (!snap.exists()) return null;
  return { id: snap.id, ...snap.data() };
}

export async function listSessions(patientId) {
  const q = query(
    collection(db, "patients", patientId, "sessions"),
    orderBy("endedAt", "desc"),
    limit(500)
  );
  const qs = await getDocs(q);
  return qs.docs.map(normalizeSession);
}

export async function listNotes(patientId) {
  const q = query(
    collection(db, "patients", patientId, "notes"),
    orderBy("sentAt", "desc"),
    limit(200)
  );
  const qs = await getDocs(q);
  return qs.docs.map(normalizeNote);
}

export function subscribePatient(patientId, onData, onError) {
  return onSnapshot(
    doc(db, "patients", patientId),
    (snap) => {
      onData(snap.exists() ? { id: snap.id, ...snap.data() } : null);
    },
    onError
  );
}

export function subscribeSessions(patientId, onData, onError) {
  const q = query(
    collection(db, "patients", patientId, "sessions"),
    orderBy("endedAt", "desc"),
    limit(500)
  );
  return onSnapshot(
    q,
    (qs) => onData(qs.docs.map(normalizeSession)),
    onError
  );
}

export function subscribeNotes(patientId, onData, onError) {
  const q = query(
    collection(db, "patients", patientId, "notes"),
    orderBy("sentAt", "desc"),
    limit(200)
  );
  return onSnapshot(
    q,
    (qs) => onData(qs.docs.map(normalizeNote)),
    onError
  );
}

/** Notes: patients/{patientId}/notes/{noteId} with fields:
 * text: string, sentAt: serverTimestamp, status: "sent" | "complete" | "read" | "failure"
 */
export async function addNote(patientId, text) {
  const ref = collection(db, "patients", patientId, "notes");
  const docRef = await addDoc(ref, {
    text,
    sentAt: nowTs(),
    status: "complete",
  });
  return {
    id: docRef.id,
    text,
    status: "complete",
    sentAt: new Date().toISOString(),
  };
}
