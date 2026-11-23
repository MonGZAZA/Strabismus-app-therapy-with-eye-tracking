import { useState } from "react";
import { signInWithEmail } from "../firebase.js";

export default function Login() {
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState("");

  const handleSubmit = async (e) => {
    e.preventDefault();
    if (!email.trim() || !password) {
      setError("Please enter your email and password.");
      return;
    }
    setSubmitting(true);
    setError("");
    try {
      await signInWithEmail(email.trim(), password);
    } catch (err) {
      setError(err?.message || "Sign-in failed.");
    } finally {
      setSubmitting(false);
    }
  };

  return (
    <main className="page">
      <div className="container" style={{ maxWidth: 420, margin: "48px auto" }}>
        <div className="card" style={{ height: "auto", gap: 14 }}>
          <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
            <img src="/logo.svg" alt="" className="logo" />
            <h2 style={{ margin: 0 }}>Doctor Portal Sign In</h2>
          </div>
          <p className="muted" style={{ margin: 0 }}>
            Sign in with your clinician credentials to view patient dashboards.
          </p>
          <form
            onSubmit={handleSubmit}
            style={{ display: "flex", flexDirection: "column", gap: 12 }}
          >
            <div>
              <label
                htmlFor="doctor-email"
                className="muted"
                style={{ display: "block", marginBottom: 4 }}
              >
                Email
              </label>
              <input
                id="doctor-email"
                type="email"
                autoComplete="email"
                value={email}
                onChange={(e) => setEmail(e.target.value)}
                placeholder="doctor@example.com"
                disabled={submitting}
              />
            </div>
            <div>
              <label
                htmlFor="doctor-password"
                className="muted"
                style={{ display: "block", marginBottom: 4 }}
              >
                Password
              </label>
              <input
                id="doctor-password"
                type="password"
                autoComplete="current-password"
                value={password}
                onChange={(e) => setPassword(e.target.value)}
                placeholder="••••••••"
                disabled={submitting}
              />
            </div>
            {error && (
              <div
                className="pill danger"
                style={{ borderRadius: 10, padding: "8px 12px" }}
              >
                {error}
              </div>
            )}
            <button type="submit" className="btn" disabled={submitting}>
              {submitting ? "Signing in…" : "Sign in"}
            </button>
          </form>
        </div>
      </div>
    </main>
  );
}
