import { useEffect, useState } from "react";
import { Routes, Route, Navigate, Link } from "react-router-dom";
import Patients from "./pages/Patients.jsx";
import Dashboard from "./pages/Dashboard.jsx";
import Attempts from "./pages/Attempts.jsx";
import Login from "./pages/Login.jsx";
import { signOutDoctor, subscribeAuth } from "./firebase.js";

function Header() {
  return (
    <header className="topbar">
      <Link to="/" className="brand">
        <img src="/logo.svg" alt="" className="logo" />
        <span>VisionAlign</span>
      </Link>
      <div className="spacer" />
      <button
        type="button"
        className="btn small outline"
        onClick={() => signOutDoctor()}
      >
        Sign out
      </button>
    </header>
  );
}

export default function App() {
  const [user, setUser] = useState(null);
  const [authReady, setAuthReady] = useState(false);

  useEffect(() => {
    let mounted = true;
    let generation = 0;
    const unsub = subscribeAuth(async (u) => {
      const version = ++generation;
      setAuthReady(false);
      let doctor = false;
      try {
        doctor = u && (await u.getIdTokenResult()).claims.doctor === true;
      } catch { /* Deny access when claims cannot be checked. */ }
      if (version !== generation) return;
      if (!mounted) return;
      setUser(u ? { doctor } : null);
      setAuthReady(true);
    });

    return () => {
      mounted = false;
      unsub();
    };
  }, []);

  if (!authReady) {
    return (
      <div className="layout">
        <main className="page">
          <div className="container">
            <div className="card">Loading…</div>
          </div>
        </main>
      </div>
    );
  }

  if (!user) {
    return (
      <div className="layout">
        <Login />
      </div>
    );
  }

  if (!user.doctor) return <main className="page"><p>Clinician access required.</p><button onClick={signOutDoctor}>Sign out</button></main>;

  return (
    <div className="layout">
      <Header />
      <Routes>
        <Route path="/" element={<Navigate to="/patients" replace />} />
        <Route path="/patients" element={<Patients />} />
        <Route path="/patients/:patientId" element={<Dashboard />} />
        <Route path="/patients/:patientId/attempts" element={<Attempts />} />
        <Route path="*" element={<div style={{ padding: 16 }}>Not found</div>} />
      </Routes>
    </div>
  );
}
