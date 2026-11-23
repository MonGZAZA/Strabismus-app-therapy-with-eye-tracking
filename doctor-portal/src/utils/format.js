const nf2 = new Intl.NumberFormat(undefined, { maximumFractionDigits: 2 });

export function toDate(v) {
  if (!v) return null;
  if (typeof v?.toDate === "function") return v.toDate();
  if (v instanceof Date) return Number.isFinite(v.getTime()) ? v : null;
  const d = new Date(v);
  return Number.isFinite(d.getTime()) ? d : null;
}

export function fmt(d) {
  const date = toDate(d);
  return date ? date.toLocaleString() : "—";
}

export function fmtMD(d) {
  const date = toDate(d);
  return date ? `${date.getMonth() + 1}/${date.getDate()}` : "—";
}

export function clamp(n, min, max) {
  return Math.max(min, Math.min(max, n));
}

export function fmt2(v) {
  return v == null || Number.isNaN(Number(v)) ? "—" : nf2.format(Number(v));
}

export function relAgo(d, now = new Date()) {
  const date = toDate(d);
  if (!(date instanceof Date) || !Number.isFinite(date.getTime())) return "—";
  const s = Math.max(0, Math.floor((now - date) / 1000));
  if (s < 60) return `${s} ${s === 1 ? "second" : "seconds"} ago`;
  const m = Math.floor(s / 60);
  if (m < 60) return `${m} ${m === 1 ? "minute" : "minutes"} ago`;
  const h = Math.floor(m / 60);
  if (h < 24) return `${h} ${h === 1 ? "hour" : "hours"} ago`;
  const dnum = Math.floor(h / 24);
  if (dnum < 30) return `${dnum} ${dnum === 1 ? "day" : "days"} ago`;
  const mon = Math.floor(dnum / 30);
  return `${mon} ${mon === 1 ? "month" : "months"} ago`;
}

export function sevClassFor(s) {
  const v = String(s || "").toLowerCase();
  if (v === "mild") return "pill ok";
  if (v === "moderate") return "pill warn";
  if (v === "severe") return "pill danger";
  return "pill";
}

export function formatDurationSec(sec) {
  if (sec == null || !Number.isFinite(Number(sec))) return "—";
  const total = Math.max(0, Math.round(Number(sec)));
  const m = Math.floor(total / 60);
  const s = total % 60;
  return `${String(m).padStart(2, "0")}:${String(s).padStart(2, "0")}`;
}

export function formatSessionMetric(session) {
  if (!session) return "—";
  if (session.accuracy != null && Number.isFinite(Number(session.accuracy))) {
    return `${fmt2(session.accuracy)}%`;
  }
  if (session.score != null && Number.isFinite(Number(session.score))) {
    return `${Math.round(Number(session.score)).toLocaleString()} pts`;
  }
  if (session.durationSec != null && Number.isFinite(Number(session.durationSec))) {
    return formatDurationSec(session.durationSec);
  }
  return "—";
}
