import { useEffect, useState, useMemo } from "react";
import { Link } from "react-router-dom";
import { collection, query, where, orderBy, onSnapshot, limit } from "firebase/firestore";
import { db, auth } from "../firebase";
import { sevClassFor } from "../utils/format.js";

export default function Patients() {
  const [patients, setPatients] = useState([]);
  const [loading, setLoading] = useState(true);

  useEffect(() => {
    const q = query(collection(db, "patients"), where("doctorUid", "==", auth.currentUser.uid), orderBy("createdAt", "desc"), limit(100));
    const unsub = onSnapshot(
      q,
      (snap) => {
        setPatients(snap.docs.map((d) => ({ id: d.id, ...d.data() })));
        setLoading(false);
      },
      () => setLoading(false)
    );
    return () => unsub();
  }, []);

  const rows = useMemo(() => patients, [patients]);

  if (loading) {
    return (
      <main style={{ width: "100%", maxWidth: "100%", margin: 0, padding: "18px 32px" }}>
        <p>Loading…</p>
      </main>
    );
  }

  const cardWidth = "clamp(300px, 92vw, 420px)";

  return (
    <main style={{ width: "100%", maxWidth: "100%", margin: 0, padding: "18px 32px" }}>
      <div style={{ maxWidth: 800, margin: "0 auto" }}>
        <div style={{ width: cardWidth, margin: "0 auto 12px" }}>
          <h2 className="h-title" style={{ margin: 0 }}>Patients</h2>
        </div>

        <div style={{ display: "flex", flexDirection: "column", alignItems: "center", gap: 12 }}>
          {rows.length === 0 && (
            <div className="card" style={{ width: cardWidth }}>
              <p>No patients found.</p>
            </div>
          )}

          {rows.map((p) => {
            const name = p.name || `${p.firstName || ""} ${p.lastName || ""}`.trim() || "Unnamed";
            const severity = p.severity || "Unknown";
            const kind = p.kind || "Unknown";
            const prog =
              typeof p.progression === "number" ? Math.max(0, Math.min(100, p.progression)) : 0;

            return (
              <div
                key={p.id}
                className="card"
                style={{
                  width: cardWidth,
                  display: "grid",
                  gridTemplateRows: "auto auto",
                  gap: 10,
                  padding: 14,
                }}
              >
                {/* Row 1: name + tags */}
                <div
                  style={{
                    display: "flex",
                    alignItems: "center",
                    justifyContent: "space-between",
                    gap: 10,
                    minWidth: 0,
                  }}
                >
                  <div
                    style={{
                      fontWeight: 800,
                      fontSize: 16,
                      lineHeight: 1.2,
                      overflow: "hidden",
                      whiteSpace: "nowrap",
                      textOverflow: "ellipsis",
                    }}
                    title={name}
                  >
                    {name}
                  </div>
                  <div style={{ display: "flex", gap: 8, flexWrap: "wrap" }}>
                    <span className="pill" title="Kind">{kind}</span>
                    <span className={sevClassFor(severity)} title="Severity">
                      Severity: {severity}
                    </span>
                  </div>
                </div>

                {/* Row 2: progression bar + percentage + open */}
                <div style={{ display: "flex", alignItems: "center", gap: 10 }}>
                  <div
                    className="progbar"
                    style={{
                      flex: 1,
                      height: 10,
                      borderRadius: 999,
                      background: "#e8eef2",
                      overflow: "hidden",
                      border: "1px solid #e5e7eb",
                    }}
                    aria-label="Progression"
                  >
                    <span
                      style={{
                        display: "block",
                        height: "100%",
                        width: `${prog}%`,
                        background: "linear-gradient(90deg, var(--marine), var(--cyan))",
                      }}
                    />
                  </div>

                  <div
                    style={{
                      fontWeight: 900,
                      minWidth: 48,
                      textAlign: "right",
                      fontSize: 18,
                      lineHeight: 1,
                    }}
                    title="Progression"
                  >
                    {Math.round(prog)}%
                  </div>

                  <Link to={`/patients/${p.id}`} className="btn" style={{ textDecoration: "none" }}>
                    Open
                  </Link>
                </div>
              </div>
            );
          })}
        </div>
      </div>
    </main>
  );
}
