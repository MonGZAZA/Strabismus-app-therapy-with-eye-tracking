import { useEffect, useState } from "react";
import { Link, useParams } from "react-router-dom";
import * as api from "../api/firestore.js";
import { toDate, relAgo, formatSessionMetric } from "../utils/format.js";

export default function Attempts() {
  const { patientId } = useParams();
  const [patient, setPatient] = useState(null);
  const [rows, setRows] = useState([]);
  const [loading, setLoading] = useState(true);
  const [err, setErr] = useState("");

  useEffect(() => {
    (async () => {
      try {
        const [p, s] = await Promise.all([
          api.getPatient(patientId),
          api.listSessions(patientId),
        ]);
        setPatient(p || { id: patientId });
        const sorted = Array.isArray(s)
          ? s.slice().sort((a, b) => {
              const ta = toDate(a.endedAt)?.getTime() ?? 0;
              const tb = toDate(b.endedAt)?.getTime() ?? 0;
              return tb - ta;
            })
          : [];
        setRows(sorted);
      } catch (e) {
        setErr(e?.message || "Load failed");
      } finally {
        setLoading(false);
      }
    })();
  }, [patientId]);

  const now = new Date();

  return (
    <main className="page">
      <div className="container">
        <div className="patient-bar">
          <div style={{ display: "flex", alignItems: "center", gap: 8 }}>
            <h2 style={{ margin: 0 }}>
              All attempts — {patient?.name || patientId}
            </h2>
            <span className="badge">{rows.length} items</span>
          </div>
          <Link className="btn outline" to={`/patients/${patientId}`}>
            Back to dashboard
          </Link>
        </div>

        {loading && <div className="card">Loading…</div>}
        {err && <div className="card">Error: {err}</div>}

        {!loading && !err && (
          <div className="card">
            <div className="table-scroll">
              <table className="table">
                <thead>
                  <tr>
                    <th>#</th>
                    <th>Ended</th>
                    <th>Exercise</th>
                    <th>Result</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {rows.map((s, i) => (
                    <tr key={s.id || i}>
                      <td className="mono">{i + 1}</td>
                      <td>{relAgo(toDate(s.endedAt), now)}</td>
                      <td className="mono">{s.exercise}</td>
                      <td>{formatSessionMetric(s)}</td>
                      <td>
                        {s.status === "completed" ? (
                          <span className="pill ok">Completed</span>
                        ) : (
                          <span className="pill warn">Aborted</span>
                        )}
                      </td>
                    </tr>
                  ))}
                  {rows.length === 0 && (
                    <tr>
                      <td colSpan={5}>No attempts</td>
                    </tr>
                  )}
                </tbody>
              </table>
            </div>
          </div>
        )}
      </div>
    </main>
  );
}
