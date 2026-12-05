// Nepal is UTC+05:45. "Today" must mean today in Nepal, not in UTC.
const NEPAL_OFFSET_MS = (5 * 60 + 45) * 60 * 1000;
const DAY_MS = 24 * 60 * 60 * 1000;

function todayInNepal() {
  return new Date(Date.now() + NEPAL_OFFSET_MS).toISOString().slice(0, 10);
}

// Start (inclusive) and end (exclusive) of a Nepal calendar day, as UTC dates
function nepalDayRange(dateStr) {
  const start = new Date(`${dateStr}T00:00:00+05:45`);
  return { start, end: new Date(start.getTime() + DAY_MS) };
}

// YYYY-MM-DD in Nepal for any instant
function nepalDateOf(date) {
  return new Date(date.getTime() + NEPAL_OFFSET_MS).toISOString().slice(0, 10);
}

// The last n Nepal calendar days ending today, oldest first
function lastNepalDays(n) {
  const todayStart = nepalDayRange(todayInNepal()).start;
  return Array.from({ length: n }, (_, i) =>
    nepalDateOf(new Date(todayStart.getTime() - (n - 1 - i) * DAY_MS))
  );
}

module.exports = { todayInNepal, nepalDayRange, nepalDateOf, lastNepalDays };
