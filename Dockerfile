# syntax=docker/dockerfile:1
# CloakBrowser MCP — Stealth Chromium + Playwright MCP Server
# Runs CloakBrowser (CDP backend) + @playwright/mcp (MCP frontend)

FROM cloakhq/cloakbrowser:latest

# ── CloakBrowser (CDP backend) ──
ENV CDP_HOST=0.0.0.0
ENV CDP_PORT=9222
ENV HEADLESS=true
ENV PROXY_SERVER=""

# ── @playwright/mcp (MCP frontend) ──
# Note: optional flags are NOT set here by default.
# Set them via docker run -e or docker-compose environment.
ENV MCP_HOST=0.0.0.0
ENV MCP_PORT=3000

# Install @playwright/mcp and Russian Trusted Root/Sub CA certificates
RUN npm install -g @playwright/mcp@latest \
  && apt-get update && apt-get install -y --no-install-recommends libnss3-tools \
  && curl -fsSL https://gu-st.ru/content/lending/russian_trusted_root_ca_pem.crt -o /usr/local/share/ca-certificates/russian_trusted_root_ca.crt \
  && curl -fsSL https://gu-st.ru/content/lending/russian_trusted_sub_ca_pem.crt -o /usr/local/share/ca-certificates/russian_trusted_sub_ca.crt \
  && update-ca-certificates \
  && mkdir -p /root/.pki/nssdb \
  && certutil -d sql:/root/.pki/nssdb -N --empty-password \
  && certutil -d sql:/root/.pki/nssdb -A -t "C,," -n "Russian Trusted Root CA" -i /usr/local/share/ca-certificates/russian_trusted_root_ca.crt \
  && certutil -d sql:/root/.pki/nssdb -A -t "C,," -n "Russian Trusted Sub CA" -i /usr/local/share/ca-certificates/russian_trusted_sub_ca.crt \
  && rm -rf /var/lib/apt/lists/*

ENV NODE_EXTRA_CA_CERTS=/etc/ssl/certs/ca-certificates.crt

# Copy entrypoint (must exist in build context)
COPY docker-entrypoint.sh /docker-entrypoint.sh
RUN chmod +x /docker-entrypoint.sh

# Ports
EXPOSE ${CDP_PORT} ${MCP_PORT}

# Healthcheck
HEALTHCHECK --interval=10s --timeout=5s --start-period=15s --retries=3 \
  CMD curl -sf "http://127.0.0.1:${CDP_PORT}/json/version" || exit 1

ENTRYPOINT ["/docker-entrypoint.sh"]
