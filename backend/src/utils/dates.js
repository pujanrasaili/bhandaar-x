// Nepal is UTC+05:45. "Today" must mean today in Nepal, not in UTC.
const NEPAL_OFFSET_MS = (5 * 60 + 45) * 60 * 1000;

function todayInNepal() {
  return new Date(Date.now() + NEPAL_OFFSET_MS).toISOString().slice(0, 10);
}

// Start (inclusive) and end (exclusive) of a Nepal calendar day, as UTC dates
function nepalDayRange(dateStr) {
  const start = new Date(`${dateStr}T00:00:00+05:45`);
  return { start, end: new Date(start.getTime() + 24 * 60 * 60 * 1000) };
}

module.exports = { todayInNepal, nepalDayRange };
