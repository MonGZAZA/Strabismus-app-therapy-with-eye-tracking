import { useEffect, useRef, useState } from "react";
import { useParams, Link } from "react-router-dom";
import * as api from "../api/firestore.js";
import {
  toDate,
  fmt,
  fmtMD,
  clamp,
  fmt2,
  relAgo,
  sevClassFor,
  formatSessionMetric,
} from "../utils/format.js";

function AutoTextArea({ value, onChange, placeholder, id }) {
  const ref = useRef(null);
  useEffect(() => {
    const el = ref.current;
    if (!el) return;
    el.style.height = "auto";
    el.style.height = Math.min(280, el.scrollHeight) + "px";
  }, [value]);
  return (
    <textarea
      id={id}
      ref={ref}
      className="no-resize"
      value={value}
      onChange={(e) => onChange(e.target.value)}
      placeholder={placeholder}
      rows={3}
      style={{ resize: "none" }}
    />
  );
}

function Donut({ value = 0, max = 3, size = 160 }) {
  const pct = clamp(max ? value / max : 0, 0, 1);
  const r = size / 2 - 14;
  const c = Math.PI * 2 * r;
  const o = c * (1 - pct);
  return (
    <svg width={size} height={size} viewBox={`0 0 ${size} ${size}`}>
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r}
        fill="none"
        stroke="#e5e7eb"
        strokeWidth="14"
      />
      <circle
        cx={size / 2}
        cy={size / 2}
        r={r}
        fill="none"
        stroke="#0f5e8c"
        strokeWidth="14"
        strokeDasharray={c}
        strokeDashoffset={o}
        strokeLinecap="round"
        transform={`rotate(-90 ${size / 2} ${size / 2})`}
      />
    </svg>
  );
}

function LineChart({ points, ymin = 0, ymax = 100, ylabel = "Accuracy (%)" }) {
  const wrapRef = useRef(null);
  const [hover, setHover] = useState(null);
  if (!points || points.length < 2) {
    return <div ref={wrapRef} className="chart-box" />;
  }

  const xs = points.map((p) => +p.x);
  const minX = Math.min(...xs);
  const maxX = Math.max(...xs);
  const minY = ymin;
  const maxY = ymax;
  const padL = 44;
  const padR = 18;
  const padT = 16;
  const padB = 28;

  const W = 640;
  const H = 220;
  const x = (t) =>
    padL + ((t - minX) / Math.max(1, maxX - minX)) * (W - padL - padR);
  const y = (v) =>
    H - padB - ((v - minY) / Math.max(1, maxY - minY)) * (H - padT - padB);
  const poly = points.map((p) => `${x(+p.x)},${y(p.y)}`).join(" ");

  const yTicks = 5;
  const yLines = Array.from({ length: yTicks + 1 }, (_, i) => ({
    v: minY + (i * (maxY - minY)) / yTicks,
    y: y(minY + (i * (maxY - minY)) / yTicks),
  }));
  const xTicks = 5;
  const xLines = Array.from({ length: xTicks + 1 }, (_, i) => ({
    t: minX + (i * (maxX - minX)) / xTicks,
    x: x(minX + (i * (maxX - minX)) / xTicks),
  }));

  const onMove = (evt) => {
    const rect = wrapRef.current.getBoundingClientRect();
    const xSvg = (evt.clientX - rect.left) * (W / Math.max(1, rect.width));
    const frac = clamp((xSvg - padL) / Math.max(1, W - padL - padR), 0, 1);
    const time = minX + frac * (maxX - minX);
    let bestI = 0;
    let bestDt = Infinity;
    points.forEach((p, i) => {
      const dt = Math.abs(+p.x - time);
      if (dt < bestDt) {
        bestDt = dt;
        bestI = i;
      }
    });
    const p = points[bestI];
    setHover({
      xpx: x(+p.x),
      ypx: y(p.y),
      label: `${fmtMD(p.x)} · ${fmt2(p.y)}%`,
    });
  };

  return (
    <div
      ref={wrapRef}
      className="chart-box no-select"
      onMouseMove={onMove}
      onMouseLeave={() => setHover(null)}
    >
      <svg width="100%" height="100%" viewBox={`0 0 ${W} ${H}`}>
        {yLines.map((g, i) => (
          <line
            key={"gy" + i}
            x1={padL}
            y1={g.y}
            x2={W - padR}
            y2={g.y}
            className="gridline"
          />
        ))}
        {xLines.map((g, i) => (
          <line
            key={"gx" + i}
            x1={g.x}
            y1={padT}
            x2={g.x}
            y2={H - padB}
            className="gridline"
          />
        ))}
        <line x1={padL} y1={H - padB} x2={W - padR} y2={H - padB} className="tick" />
        <line x1={padL} y1={H - padB} x2={padL} y2={padT} className="tick" />
        {yLines.map((g, i) => (
          <text
            key={"yl" + i}
            x={padL - 8}
            y={g.y + 4}
            textAnchor="end"
            className="axis-label"
          >
            {Math.round(g.v)}
          </text>
        ))}
        {xLines.map((g, i) => (
          <text
            key={"xl" + i}
            x={g.x}
            y={H - padB + 16}
            textAnchor="middle"
            className="axis-label"
          >
            {fmtMD(new Date(minX + (i * (maxX - minX)) / xTicks))}
          </text>
        ))}
        <text
          x={12}
          y={(H - padB + padT) / 2}
          className="axis-label"
          transform={`rotate(-90 12 ${(H - padB + padT) / 2})`}
        >
          {ylabel}
        </text>
        <polyline points={poly} fill="none" stroke="#0f5e8c" strokeWidth="2.2" />
        {hover && (
          <>
            <line
              x1={hover.xpx}
              y1={padT}
              x2={hover.xpx}
              y2={H - padB}
              stroke="#94a3b8"
              strokeDasharray="3,3"
            />
            <circle cx={hover.xpx} cy={hover.ypx} r="4" fill="#0f5e8c" />
          </>
        )}
      </svg>
      {hover && (
        <div
          className="chart-tooltip"
          style={{
            left: `${clamp((hover.xpx / W) * 100, 4, 82)}%`,
            top: `${clamp((hover.ypx / H) * 100, 4, 82)}%`,
          }}
        >
          {hover.label}
        </div>
      )}
    </div>
  );
}

export default function Dashboard() {
  const { patientId } = useParams();
  const [patient, setPatient] = useState(null);
  const [sessions, setSessions] = useState([]);
  const [notes, setNotes] = useState([]);
  const [note, setNote] = useState("");
  const [accRange, setAccRange] = useState("30d");
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState("");

  useEffect(() => {
    let mounted = true;
    setLoading(true);
    setError("");

    let gotPatient = false;
    let gotSessions = false;
    let gotNotes = false;

    const maybeReady = () => {
      if (mounted && gotPatient && gotSessions && gotNotes) {
        setLoading(false);
      }
    };

    const handleError = (e) => {
      if (!mounted) return;
      setError(e?.message || "Load failed");
      setLoading(false);
    };

    const unsubPatient = api.subscribePatient(
      patientId,
      (p) => {
        if (!mounted) return;
        setPatient(p || {});
        gotPatient = true;
        maybeReady();
      },
      handleError
    );

    const unsubSessions = api.subscribeSessions(
      patientId,
      (s) => {
        if (!mounted) return;
        const normSessions = (Array.isArray(s) ? s : [])
          .map((x) => {
            const accNum = x.accuracy == null ? null : Number(x.accuracy);
            return {
              ...x,
              accuracy: accNum != null && Number.isFinite(accNum) ? accNum : null,
              durationMin: Number.isFinite(+x.durationMin) ? +x.durationMin : 0,
              endedAt: toDate(x.endedAt),
            };
          })
          .filter(
            (x) =>
              x.endedAt instanceof Date && Number.isFinite(x.endedAt.getTime())
          )
          .sort((a, b) => b.endedAt - a.endedAt);

        setSessions(normSessions);
        gotSessions = true;
        maybeReady();
      },
      handleError
    );

    const unsubNotes = api.subscribeNotes(
      patientId,
      (n) => {
        if (!mounted) return;
        setNotes(Array.isArray(n) ? n : []);
        gotNotes = true;
        maybeReady();
      },
      handleError
    );

    return () => {
      mounted = false;
      unsubPatient();
      unsubSessions();
      unsubNotes();
    };
  }, [patientId]);

  if (loading) {
    return (
      <main className="page">
        <div className="container">
          <div className="card">Loading…</div>
        </div>
      </main>
    );
  }
  if (error) {
    return (
      <main className="page">
        <div className="container">
          <div className="card">Error: {error}</div>
          <div style={{ marginTop: 8 }}>
            <Link className="btn outline" to="/patients">
              Back
            </Link>
          </div>
        </div>
      </main>
    );
  }

  const now = new Date();

  const todayKey = (() => {
    const d = new Date();
    d.setHours(0, 0, 0, 0);
    return d.toISOString();
  })();
  const isToday = (d) => {
    if (!(d instanceof Date)) return false;
    const a = new Date(d);
    a.setHours(0, 0, 0, 0);
    return a.toISOString() === todayKey;
  };

  const completed = sessions.filter((s) => s?.status === "completed");
  const completedWithAcc = completed.filter(
    (s) => s.accuracy != null && Number.isFinite(Number(s.accuracy))
  );
  const last = sessions[0];

  const lastAgo = (() => {
    if (!(last?.endedAt instanceof Date)) return "—";
    const ms = now - last.endedAt;
    const m = Math.max(0, Math.floor(ms / 60000));
    if (m < 60) return `${m}m ago`;
    const h = Math.floor(m / 60);
    if (h < 24) return `${h}h ago`;
    const d = Math.floor(h / 24);
    return `${d}d ago`;
  })();

  const severity = patient?.severity || "—";
  const todayAttempts = completed.filter((s) => isToday(s.endedAt)).length;
  const todayGoal = Number.isFinite(+patient?.dailyGoal) ? +patient.dailyGoal : 3;
  const firstDay = sessions.length
    ? sessions[sessions.length - 1].endedAt
    : null;
  const totalTherapyDays = firstDay
    ? Math.max(1, Math.ceil((now - firstDay) / 864e5))
    : 0;
  const progressionPct = Math.max(
    0,
    Math.min(100, Number(patient?.progression ?? 0))
  );

  const accDays = accRange === "7d" ? 7 : accRange === "30d" ? 30 : 90;
  const accSeries = completedWithAcc
    .filter((s) => now - s.endedAt <= accDays * 864e5)
    .slice()
    .reverse()
    .map((s) => ({ x: s.endedAt, y: clamp(Number(s.accuracy), 0, 100) }));

  const lastAccuracy = completedWithAcc.length
    ? clamp(Number(completedWithAcc[0].accuracy), 0, 100)
    : null;
  const bestAcc = completedWithAcc.length
    ? Math.max(...completedWithAcc.map((s) => clamp(Number(s.accuracy), 0, 100)))
    : null;
  const avgAcc = completedWithAcc.length
    ? completedWithAcc.reduce((a, b) => a + clamp(Number(b.accuracy), 0, 100), 0) /
      completedWithAcc.length
    : null;
  const totalAttempts = sessions.length;

  const latestNote = notes.length
    ? notes.slice().sort((a, b) => toDate(b.sentAt) - toDate(a.sentAt))[0]
    : null;

  const sendNote = async () => {
    if (!note.trim()) return;
    try {
      await api.addNote(patientId, note.trim());
      setNote("");
    } catch (e) {
      alert("Failed to send note: " + (e.message || e));
    }
  };

  const name =
    patient?.name ||
    `${patient?.firstName || ""} ${patient?.lastName || ""}`.trim() ||
    patientId;

  return (
    <main className="page">
      <div className="container">
        <div className="patient-bar">
          <div
            style={{
              display: "flex",
              gap: 8,
              flexWrap: "wrap",
              alignItems: "center",
            }}
          >
            <h2 style={{ margin: 0 }}>{name}</h2>
            <span className="pill">
              {patient?.kind
                ? patient.kind.charAt(0).toUpperCase() + patient.kind.slice(1)
                : "—"}
            </span>
            <span className={sevClassFor(severity)}>Severity: {severity}</span>
          </div>
          <Link className="btn outline" to="/patients">
            Back
          </Link>
        </div>

        <div className="grid4">
          {/* Today */}
          <div className="card" style={{ gridColumn: "1 / span 1", gridRow: "1 / span 2" }}>
            <div className="stat-title">Today attempt</div>
            <div className="today-wrap">
              <Donut value={todayAttempts} max={todayGoal} />
              <div>
                <div className="today-num" style={{ textAlign: "center" }}>
                  {todayAttempts}/{todayGoal}
                </div>
                <div className="today-caption" style={{ textAlign: "center" }}>
                  Goal per day
                </div>
              </div>
            </div>
          </div>

          {/* KPIs */}
          <div className="card" style={{ gridColumn: "2 / span 1", gridRow: "1 / span 1" }}>
            <div className="stat-title">Last session</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {lastAgo}
            </div>
            <div className="muted">{last ? fmt(last.endedAt) : "—"}</div>
          </div>
          <div className="card" style={{ gridColumn: "3 / span 1", gridRow: "1 / span 1" }}>
            <div className="stat-title">Best accuracy</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {bestAcc == null ? "—" : `${fmt2(bestAcc)}%`}
            </div>
            <div className="muted">Peak score</div>
          </div>
          <div className="card" style={{ gridColumn: "2 / span 1", gridRow: "2 / span 1" }}>
            <div className="stat-title">Last accuracy</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {lastAccuracy == null ? "—" : `${fmt2(lastAccuracy)}%`}
            </div>
            <div className="muted">Most recent session</div>
          </div>
          <div className="card" style={{ gridColumn: "3 / span 1", gridRow: "2 / span 1" }}>
            <div className="stat-title">Latest note</div>
            {latestNote ? (
              <>
                <div className="muted" style={{ marginTop: 4 }}>
                  {fmt(toDate(latestNote.sentAt))}
                </div>
                <div
                  style={{
                    marginTop: 8,
                    padding: "8px 10px",
                    border: "1px solid var(--line)",
                    borderRadius: "8px",
                    background: "#fff",
                    maxHeight: "calc(100% - 48px)",
                    overflow: "auto",
                    whiteSpace: "pre-wrap",
                  }}
                >
                  {latestNote.text}
                </div>
              </>
            ) : (
              <div className="muted" style={{ marginTop: 6 }}>
                No notes yet
              </div>
            )}
          </div>

          {/* Quick note */}
          <div className="card" style={{ gridColumn: "4 / span 1", gridRow: "1 / span 2" }}>
            <div className="stat-title">Quick note</div>
            <div
              style={{
                display: "flex",
                flexDirection: "column",
                gap: 8,
                marginTop: 8,
                height: "calc(100% - 40px)",
              }}
            >
              <AutoTextArea
                id="quickNoteBox"
                placeholder="Write a note to the patient…"
                value={note}
                onChange={setNote}
              />
              <button className="btn" onClick={sendNote}>
                Send note
              </button>
              <div className="muted">Auto-expands. Drag is disabled.</div>
            </div>
          </div>

          {/* Accuracy chart */}
          <div className="card" style={{ gridColumn: "2 / span 2", gridRow: "3 / span 2" }}>
            <div className="chart-toolbar">
              <div className="title">ACCURACY</div>
              <div className="seg">
                {["7d", "30d", "90d"].map((r) => (
                  <button
                    key={r}
                    className={`segbtn ${accRange === r ? "is-active" : ""}`}
                    onClick={() => setAccRange(r)}
                  >
                    {r}
                  </button>
                ))}
              </div>
            </div>
            <LineChart points={accSeries} ymin={0} ymax={100} ylabel="Accuracy (%)" />
          </div>

          {/* KPIs */}
          <div className="card" style={{ gridColumn: "1 / span 1", gridRow: "3 / span 1" }}>
            <div className="stat-title">Total therapy days</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {totalTherapyDays}
            </div>
            <div className="muted">Since first session</div>
          </div>
          <div className="card" style={{ gridColumn: "4 / span 1", gridRow: "3 / span 1" }}>
            <div className="stat-title">Progression</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {fmt2(progressionPct)}%
            </div>
            <div className="progbar">
              <span style={{ width: `${clamp(progressionPct, 0, 100)}%` }} />
            </div>
          </div>
          <div className="card" style={{ gridColumn: "1 / span 1", gridRow: "4 / span 1" }}>
            <div className="stat-title">Total attempts</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {totalAttempts}
            </div>
            <div className="muted">All-time</div>
          </div>
          <div className="card" style={{ gridColumn: "4 / span 1", gridRow: "4 / span 1" }}>
            <div className="stat-title">Average accuracy</div>
            <div className="big-num" style={{ marginTop: 6 }}>
              {avgAcc == null ? "—" : `${fmt2(avgAcc)}%`}
            </div>
            <div className="muted">Across all sessions</div>
          </div>

          {/* Doctor notes table: relative time + blue for 'read' */}
          <div id="notes" className="card span-2c span-3r scroll">
            <h3>Doctor notes</h3>
            <div className="table-scroll">
              <table className="table">
                <thead>
                  <tr>
                    <th>Ago</th>
                    <th>Text</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {notes.map((n) => {
                    const t = toDate(n.sentAt);
                    const status = String(n.status || "sent").toLowerCase();
                    let pillClass = "pill";
                    if (status === "complete") pillClass = "pill ok";
                    else if (status === "failure") pillClass = "pill warn";
                    else if (status === "read") pillClass = "pill info";
                    return (
                      <tr key={n.id}>
                        <td>{relAgo(t, now)}</td>
                        <td>{n.text}</td>
                        <td>
                          <span className={pillClass}>{status}</span>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>
          </div>

          {/* Recent attempts */}
          <div className="card span-2c span-3r scroll">
            <div className="section" style={{ marginBottom: 8 }}>
              <h3 style={{ margin: 0 }}>Recent attempts</h3>
              <Link className="btn outline" to={`/patients/${patientId}/attempts`}>
                View all
              </Link>
            </div>
            <div className="table-scroll">
              <table className="table">
                <thead>
                  <tr>
                    <th>Ended</th>
                    <th>Exercise</th>
                    <th>Result</th>
                    <th>Status</th>
                  </tr>
                </thead>
                <tbody>
                  {sessions.slice(0, 5).map((s) => (
                    <tr key={s.id}>
                      <td>{relAgo(s.endedAt, now)}</td>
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
                </tbody>
              </table>
            </div>
          </div>
        </div>
      </div>
    </main>
  );
}
