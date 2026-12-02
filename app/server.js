const http = require('node:http');
const os = require('node:os');

// Baked into the image at build time (see Dockerfile), so every response
// tells you exactly which commit is serving it.
const VERSION = process.env.GIT_SHA || 'dev';

// One JSON object per line on stdout. ECS ships stdout to CloudWatch Logs,
// and JSON lines are queryable there with Logs Insights.
function log(fields) {
  console.log(JSON.stringify({ time: new Date().toISOString(), ...fields }));
}

function handler(req, res) {
  const { pathname } = new URL(req.url, 'http://localhost');
  let status = 200;
  let body;

  if (pathname === '/health') {
    // The load balancer calls this every 15s to decide if the task gets traffic.
    body = { status: 'ok' };
  } else if (pathname === '/') {
    // host = container hostname, so refreshing shows the ALB spreading
    // requests across the two tasks.
    body = { message: 'Hello from ECS Fargate', version: VERSION, host: os.hostname() };
  } else if (pathname === '/boom') {
    // Deliberate 500, used to trip the CloudWatch 5xx alarm.
    status = 500;
    body = { error: 'deliberate failure for alarm testing' };
  } else {
    status = 404;
    body = { error: 'not found' };
  }

  res.writeHead(status, { 'Content-Type': 'application/json' });
  res.end(JSON.stringify(body));

  if (pathname !== '/health') {
    log({ method: req.method, path: pathname, status, version: VERSION });
  }
}

function createServer() {
  return http.createServer(handler);
}

if (require.main === module) {
  const port = Number(process.env.PORT) || 3000;
  const server = createServer();
  server.listen(port, () => log({ msg: 'listening', port, version: VERSION }));

  // ECS sends SIGTERM when it replaces a task during a deploy. Finish
  // in-flight requests, then exit, so a deploy drops no requests.
  process.on('SIGTERM', () => {
    log({ msg: 'SIGTERM received, draining' });
    server.close(() => process.exit(0));
  });
}

module.exports = { createServer };
