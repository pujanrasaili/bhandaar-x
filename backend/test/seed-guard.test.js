const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const path = require('node:path');

const seedPath = path.join(__dirname, '..', 'prisma', 'seed.js');

const cases = [
  {
    name: 'Rejects missing production passwords',
  },
  {
    name: 'Rejects a short production password',
    admin: 'short',
    staff: 'test-staff-password-long',
  },
  {
    name: 'Rejects identical production passwords',
    admin: 'same-test-password',
    staff: 'same-test-password',
  },
  {
    name: 'Rejects whitespace-only passwords',
    admin: ' '.repeat(16),
    staff: 'test-staff-password-long',
  },
  {
    name: 'Rejects passwords exceeding bcrypt byte limit',
    admin: 'a'.repeat(73),
    staff: 'test-staff-password-long',
  },
];

for (const item of cases) {
  test(item.name, () => {
    const env = {
      ...process.env,
      NODE_ENV: 'production',
      DATABASE_URL:
        'postgresql://unused:unused@127.0.0.1:1/seed_guard_test?connect_timeout=1',
    };

    delete env.SEED_ADMIN_PASSWORD;
    delete env.SEED_STAFF_PASSWORD;

    if (item.admin !== undefined) {
      env.SEED_ADMIN_PASSWORD = item.admin;
    }

    if (item.staff !== undefined) {
      env.SEED_STAFF_PASSWORD = item.staff;
    }

    const result = spawnSync(process.execPath, [seedPath], {
      env,
      encoding: 'utf8',
      timeout: 10000,
    });

    assert.ifError(result.error);
    assert.equal(result.status, 1);

    assert.match(
      result.stderr,
      /Production seeding requires distinct passwords/
    );
  });
}