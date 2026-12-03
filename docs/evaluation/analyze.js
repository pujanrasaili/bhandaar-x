// Summarises the usability evaluation. No dependencies.
// Usage (from the repo root): node docs/evaluation/analyze.js [data-folder]
const fs = require('fs');
const path = require('path');

const dir = process.argv[2] ? path.resolve(process.argv[2]) : path.join(__dirname, 'data');

function fail(message) {
  console.error(`Data problem: ${message}`);
  process.exit(1);
}

// Plain CSV: no quoted commas. Keep free-text comments in the observation sheet instead.
function readCsv(file) {
  const lines = fs
    .readFileSync(path.join(dir, file), 'utf8')
    .split(/\r?\n/)
    .filter((l) => l.trim() !== '');
  if (lines.length < 2) fail(`${file} has no data rows`);
  const header = lines[0].split(',').map((h) => h.trim());
  return lines.slice(1).map((line, i) => {
    const cells = line.split(',').map((c) => c.trim());
    if (cells.length !== header.length) {
      fail(`${file}, line ${i + 2}: expected ${header.length} columns, found ${cells.length}`);
    }
    return Object.fromEntries(header.map((h, j) => [h, cells[j]]));
  });
}

const mean = (xs) => xs.reduce((a, b) => a + b, 0) / xs.length;
const median = (xs) => {
  const s = [...xs].sort((a, b) => a - b);
  const mid = Math.floor(s.length / 2);
  return s.length % 2 ? s[mid] : (s[mid - 1] + s[mid]) / 2;
};
const pct = (n, d) => `${Math.round((n / d) * 100)}%`;
const isYN = (v) => ['Y', 'N'].includes(String(v).toUpperCase());
const yes = (v) => String(v).toUpperCase() === 'Y';

// ---------- Tasks ----------
const tasks = readCsv('tasks.csv');
tasks.forEach((r, i) => {
  const where = `tasks.csv, row ${i + 2} (${r.participant}, ${r.task})`;
  if (!isYN(r.completed_unaided) || !isYN(r.needed_help)) fail(`${where}: use Y or N`);
  if (!Number.isFinite(Number(r.time_seconds)) || Number(r.time_seconds) < 0) fail(`${where}: time_seconds must be a number`);
  if (!Number.isInteger(Number(r.errors)) || Number(r.errors) < 0) fail(`${where}: errors must be a whole number`);
});

const byTask = {};
for (const r of tasks) (byTask[r.task] ||= []).push(r);

console.log('\nTASK RESULTS');
console.table(
  Object.keys(byTask)
    .sort()
    .map((task) => {
      const rows = byTask[task];
      const unaided = rows.filter((r) => yes(r.completed_unaided));
      const helped = rows.filter((r) => yes(r.needed_help));
      const times = unaided.map((r) => Number(r.time_seconds));
      return {
        Task: task,
        Attempts: rows.length,
        'Completed unaided': `${unaided.length}/${rows.length} (${pct(unaided.length, rows.length)})`,
        'Needed help': `${helped.length}/${rows.length}`,
        'Median time, unaided (s)': times.length ? median(times) : '-',
        'Mean errors': mean(rows.map((r) => Number(r.errors))).toFixed(1),
      };
    })
);
const totalUnaided = tasks.filter((r) => yes(r.completed_unaided)).length;
console.log(`Overall completed unaided: ${totalUnaided}/${tasks.length} (${pct(totalUnaided, tasks.length)})`);

// ---------- SUS ----------
const sus = readCsv('sus.csv');
const susRows = sus.map((r) => {
  let sum = 0;
  for (let q = 1; q <= 10; q++) {
    const v = Number(r[`q${q}`]);
    if (!Number.isInteger(v) || v < 1 || v > 5) fail(`sus.csv, ${r.participant}, q${q}: use a whole number from 1 to 5`);
    // Odd items are worded positively, even items negatively
    sum += q % 2 === 1 ? v - 1 : 5 - v;
  }
  return { Participant: r.participant, 'SUS score': sum * 2.5, 'Would use': r.would_use || '-' };
});

console.log('\nSUS (0-100)');
console.table(susRows);
const scores = susRows.map((r) => r['SUS score']);
console.log(
  `n = ${scores.length}, mean ${mean(scores).toFixed(1)}, median ${median(scores)}, ` +
    `min ${Math.min(...scores)}, max ${Math.max(...scores)}, at or above 68: ${scores.filter((s) => s >= 68).length}/${scores.length}`
);

// ---------- Consistency ----------
const a = new Set(tasks.map((r) => r.participant));
const b = new Set(sus.map((r) => r.participant));
const onlyA = [...a].filter((p) => !b.has(p));
const onlyB = [...b].filter((p) => !a.has(p));
if (onlyA.length || onlyB.length) {
  console.warn(`\nWarning: in tasks.csv only: ${onlyA.join(', ') || '-'}; in sus.csv only: ${onlyB.join(', ') || '-'}`);
}
console.log(`\nParticipants: ${[...a].sort().join(', ')}`);
