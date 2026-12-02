const test = require('node:test');
const assert = require('node:assert');
const { createServer } = require('./server');

async function start(t) {
  const server = createServer();
  await new Promise((resolve) => server.listen(0, resolve));
  t.after(() => {
    server.closeAllConnections();
    server.close();
  });
  return `http://127.0.0.1:${server.address().port}`;
}

test('GET /health returns 200 ok', async (t) => {
  const base = await start(t);
  const res = await fetch(`${base}/health`);
  assert.equal(res.status, 200);
  assert.deepEqual(await res.json(), { status: 'ok' });
});

test('GET / returns version and host', async (t) => {
  const base = await start(t);
  const res = await fetch(`${base}/`);
  const body = await res.json();
  assert.equal(res.status, 200);
  assert.ok(body.version);
  assert.ok(body.host);
});

test('unknown path returns 404', async (t) => {
  const base = await start(t);
  const res = await fetch(`${base}/nope`);
  assert.equal(res.status, 404);
});
