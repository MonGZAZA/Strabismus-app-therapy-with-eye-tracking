// Firebase bootstrap. Do NOT import from "../firebase.js" here.
import { initializeApp } from "firebase/app";
import {
  getFirestore,
  serverTimestamp,
  collection,
  query,
  limit,
  getDocs,
} from "firebase/firestore";
import {
  getAuth,
  signInWithEmailAndPassword,
  signOut,
  onAuthStateChanged,
} from "firebase/auth";

const requiredEnv = [
  "VITE_FB_API_KEY",
  "VITE_FB_AUTH_DOMAIN",
  "VITE_FB_PROJECT_ID",
  "VITE_FB_BUCKET",
  "VITE_FB_SENDER_ID",
  "VITE_FB_APP_ID",
];
const missingEnv = requiredEnv.filter((key) => !import.meta.env[key]);
if (missingEnv.length > 0) {
  console.error(
    `Missing Firebase environment variables (${missingEnv.join(", ")}). Copy .env.example to .env.local and fill in the missing keys.`
  );
}

const firebaseConfig = {
  apiKey: import.meta.env.VITE_FB_API_KEY,
  authDomain: import.meta.env.VITE_FB_AUTH_DOMAIN,
  projectId: import.meta.env.VITE_FB_PROJECT_ID,
  storageBucket: import.meta.env.VITE_FB_BUCKET,
  messagingSenderId: import.meta.env.VITE_FB_SENDER_ID,
  appId: import.meta.env.VITE_FB_APP_ID,
  ...(import.meta.env.VITE_FB_MEASUREMENT_ID
    ? { measurementId: import.meta.env.VITE_FB_MEASUREMENT_ID }
    : {}),
};

const app = initializeApp(firebaseConfig);

export const db = getFirestore(app);
export const auth = getAuth(app);

// timestamp helper
export const nowTs = serverTimestamp;
// legacy alias if referenced elsewhere
export const serverTs = serverTimestamp;

export function signInWithEmail(email, password) {
  return signInWithEmailAndPassword(auth, email, password);
}

export function signOutDoctor() {
  return signOut(auth);
}

export function subscribeAuth(cb) {
  return onAuthStateChanged(auth, cb);
}

// Dev-only auto sign-in helper
export async function signInDoctor() {
  if (!import.meta.env.DEV) return false;
  const email = import.meta.env.VITE_DOCTOR_EMAIL;
  const pass = import.meta.env.VITE_DOCTOR_PASSWORD;
  if (!email || !pass) return false;
  await signInWithEmailAndPassword(auth, email, pass);
  return true;
}

export function onAuthReady(cb) {
  const unsub = onAuthStateChanged(auth, () => {
    try {
      cb();
    } finally {
      unsub();
    }
  });
  return unsub;
}

export async function pingFirestore() {
  try {
    await getDocs(query(collection(db, "patients"), limit(1)));
    console.log("FB OK");
  } catch (e) {
    console.error("FB ERROR", e);
  }
}
