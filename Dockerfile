# Small base image: less to download on every task start, fewer CVEs to scan.
FROM node:24-alpine

ENV NODE_ENV=production
# The port the app listens on. Must match container_port in infra/variables.tf.
ENV PORT=8080

WORKDIR /app
COPY app/package.json app/server.js ./

# The pipeline passes the commit SHA here so the running app can report it.
ARG GIT_SHA=dev
ENV GIT_SHA=$GIT_SHA

# Don't run as root inside the container.
USER node
EXPOSE 3000

# Run node directly (not via npm) so it is PID 1 and receives SIGTERM from ECS.
CMD ["node", "server.js"]
