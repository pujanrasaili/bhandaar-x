const test = require('node:test');
const assert = require('node:assert/strict');
const { spawnSync } = require('node:child_process');
const { randomBytes } = require('node:crypto');
const path = require('node:path');

const appPath = path.join(__dirname, '..', 'src', 'app.js');

const probe = `
  const app = require(process.argv[1]);

  const server = app.listen(0, '127.0.0.1', async () => {
    try {
      const base = 'http://127.0.0.1:' + server.address().port;

      const response = await fetch(base + '/api/auth/register-shop', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: '{}'
      });

      const body = await response.json();

      console.log(
        'REGISTRATION_RESULT=' +
        JSON.stringify({ status: response.status, body })
      );
    } catch (error) {
      console.error(error);
      process.exitCode = 1;
    } finally {
      server.close();
    }
  });
`;

function runProbe(nodeEnv, setting) {
  const env = {
    ...process.env,
    NODE_ENV: nodeEnv,
    JWT_SECRET: randomBytes(32).toString('hex'),
    DATABASE_URL:
      'postgresql://unused:unused@127.0.0.1:1/registration_test?connect_timeout=1',
    TRUST_PROXY: 'false',
  };

  delete env.ALLOW_PUBLIC_REGISTRATION;

  if (setting !== undefined) {
    env.ALLOW_PUBLIC_REGISTRATION = setting;
  }

  return spawnSync(process.execPath, ['-e', probe, appPath], {
    cwd: __dirname,
    env,
    encoding: 'utf8',
    timeout: 15000,
  });
}

function getResponse(nodeEnv, setting) {
  const result = runProbe(nodeEnv, setting);

  assert.ifError(result.error);
  assert.equal(result.status, 0, result.stderr);

  const line = result.stdout
    .split(/\r?\n/)
    .find((value) => value.startsWith('REGISTRATION_RESULT='));

  assert.ok(line, 'Expected an HTTP response');

  return JSON.parse(line.slice('REGISTRATION_RESULT='.length));
}

test('Production disables registration by default', () => {
  const response = getResponse('production');

  assert.equal(response.status, 403);
  assert.equal(
    response.body.error,
    'Business registration is currently closed.'
  );
});

test('Development enables registration by default', () => {
  const response = getResponse('development');

  assert.ok([400, 422].includes(response.status));
});

test('Explicit false disables development registration', () => {
  const response = getResponse('development', 'false');

  assert.equal(response.status, 403);
});

test('Explicit true enables production registration', () => {
  const response = getResponse('production', 'true');

  assert.ok([400, 422].includes(response.status));
});

test('Invalid registration settings prevent startup', () => {
  const result = runProbe('production', 'invalid');

  assert.ifError(result.error);
  assert.notEqual(result.status, 0);

  assert.match(
    result.stderr,
    /ALLOW_PUBLIC_REGISTRATION must be true or false/
  );
});