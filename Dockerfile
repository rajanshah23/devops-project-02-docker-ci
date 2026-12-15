# ==========================================
# STAGE 1: Build Stage
# ==========================================

# Use Node.js 22 on Alpine Linux as the base image
FROM node:22-alpine AS builder

# Set the working directory inside the container
WORKDIR /app

# Copy package files first for better Docker layer caching
COPY package*.json ./

# Update Alpine packages and upgrade npm to the latest version
RUN apk update && apk upgrade --no-cache && npm install -g npm@latest

# Install project dependencies using the package-lock.json
RUN npm ci

# Copy the remaining application files into the container
COPY . .


# ==========================================
# STAGE 2: Production Stage
# ==========================================

# Create a separate production image using Node.js 22 Alpine
FROM node:22-alpine AS production

# Set the working directory
WORKDIR /app

# Set the application environment to production
ENV NODE_ENV=production

# Update Alpine packages to fix known OS vulnerabilities
RUN apk update && apk upgrade --no-cache

# Copy package files into the production image
COPY package*.json ./

# Install the latest npm and production dependencies only
RUN npm install -g npm@latest && npm ci --omit=dev

# Copy application source code from the builder stage
# Set ownership to the non-root node user
COPY --chown=node:node --from=builder /app/src ./src
COPY --chown=node:node --from=builder /app/public ./public

# Run the application as a non-root user for better security
USER node

# Document the port used by the application
EXPOSE 3000

# Check application health every 30 seconds
HEALTHCHECK --interval=30s --timeout=3s --start-period=5s --retries=3 \
  CMD wget -qO- http://localhost:3000/api/health || exit 1

# Start the Node.js application
CMD ["node", "src/index.js"]