# Web Deployment Guide

This guide explains how to deploy the Google Workspace MCP Server for web-based clients.

## Quick Start for Web

### 1. Setup Environment

```bash
# Copy the web-optimized environment template
cp .env.web .env

# Edit .env with your Google OAuth credentials
# Update OAUTH_ALLOWED_ORIGINS with your web app URLs
nano .env  # or use your favorite editor
```

### 2. Configure Google Cloud Console

#### Create OAuth 2.0 Credentials (Web Application)

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create or select a project
3. Navigate to **APIs & Services → Credentials**
4. Click **Create Credentials → OAuth Client ID**
5. Select **Web Application** as the application type
6. Add authorized redirect URIs:
   - Development: `http://localhost:8000/oauth2callback`
   - Production: `https://yourdomain.com/oauth2callback`
7. Download credentials and note the Client ID and Client Secret

#### Enable Required APIs

Enable these Google APIs in your project:
- [Gmail API](https://console.cloud.google.com/flows/enableapi?apiid=gmail.googleapis.com)
- [Google Drive API](https://console.cloud.google.com/flows/enableapi?apiid=drive.googleapis.com)
- [Google Calendar API](https://console.cloud.google.com/flows/enableapi?apiid=calendar-json.googleapis.com)
- [Google Docs API](https://console.cloud.google.com/flows/enableapi?apiid=docs.googleapis.com)
- [Google Sheets API](https://console.cloud.google.com/flows/enableapi?apiid=sheets.googleapis.com)
- [Google Slides API](https://console.cloud.google.com/flows/enableapi?apiid=slides.googleapis.com)
- [Google Forms API](https://console.cloud.google.com/flows/enableapi?apiid=forms.googleapis.com)
- [Google Tasks API](https://console.cloud.google.com/flows/enableapi?apiid=tasks.googleapis.com)

### 3. Start the Server

```bash
# Install dependencies
uv sync

# Start in HTTP mode with OAuth 2.1
uv run main.py --transport streamable-http --tool-tier core

# The server will start on http://localhost:8000
```

You should see output like:
```
🔧 Google Workspace MCP Server
===================================
📋 Server Information:
   📦 Version: 1.5.5
   🌐 Transport: streamable-http
   🔗 URL: http://localhost:8000
   🔐 OAuth Callback: http://localhost:8000/oauth2callback
   👤 Mode: Multi-user

🚀 Starting HTTP server on http://localhost:8000
✅ Ready for MCP connections
```

### 4. Test the Server

```bash
# Check health endpoint
curl http://localhost:8000/health

# Expected response:
# {"status":"healthy","service":"workspace-mcp","version":"1.5.5","transport":"streamable-http"}
```

## Web Client Configuration

### MCP Protocol Endpoint

Your web client should connect to:
```
http://localhost:8000/mcp/
```

For production:
```
https://yourdomain.com/mcp/
```

### Authentication Flow

The server uses OAuth 2.1 with the following endpoints:

- **Authorization**: `http://localhost:8000/oauth2/authorize`
- **Token**: `http://localhost:8000/oauth2/token`
- **Registration**: `http://localhost:8000/oauth2/register`
- **Metadata**: `http://localhost:8000/.well-known/oauth-authorization-server`

#### Example: MCP Client Configuration

```json
{
  "mcpServers": {
    "google-workspace": {
      "url": "http://localhost:8000/mcp/",
      "transport": "http",
      "auth": {
        "type": "oauth2.1",
        "authorizationEndpoint": "http://localhost:8000/oauth2/authorize",
        "tokenEndpoint": "http://localhost:8000/oauth2/token"
      }
    }
  }
}
```

## Web Application Integration

### HTML/JavaScript Example

See `examples/web-client.html` for a complete working example.

Basic integration:

```javascript
// Connect to MCP server
const mcpClient = new MCPClient({
  serverUrl: 'http://localhost:8000/mcp/',
  authConfig: {
    clientId: 'your-google-client-id',
    authUrl: 'http://localhost:8000/oauth2/authorize',
    tokenUrl: 'http://localhost:8000/oauth2/token'
  }
});

// Initialize connection
await mcpClient.connect();

// List available tools
const tools = await mcpClient.listTools();

// Call a tool
const result = await mcpClient.callTool('search_gmail_messages', {
  user_google_email: 'user@example.com',
  query: 'subject:important',
  max_results: 10
});
```

### React/Vue/Angular Integration

```typescript
import { MCPClient } from '@modelcontextprotocol/client';

const client = new MCPClient({
  serverUrl: process.env.REACT_APP_MCP_SERVER_URL || 'http://localhost:8000/mcp/',
  transport: 'http',
  auth: {
    type: 'oauth2.1',
    clientId: process.env.REACT_APP_GOOGLE_CLIENT_ID,
    authorizationEndpoint: process.env.REACT_APP_AUTH_ENDPOINT,
    tokenEndpoint: process.env.REACT_APP_TOKEN_ENDPOINT,
  }
});

export default client;
```

## Production Deployment

### Environment Variables

Update your `.env` for production:

```bash
# Server configuration
WORKSPACE_MCP_BASE_URI="https"
WORKSPACE_MCP_PORT=443
WORKSPACE_EXTERNAL_URL="https://api.yourdomain.com"

# OAuth 2.1 (required for web)
MCP_ENABLE_OAUTH21=true

# CORS origins (your web app domains)
OAUTH_ALLOWED_ORIGINS="https://app.yourdomain.com,https://yourdomain.com"

# OAuth redirect (must match Google Console)
GOOGLE_OAUTH_REDIRECT_URI="https://api.yourdomain.com/oauth2callback"

# Remove insecure transport for production
# OAUTHLIB_INSECURE_TRANSPORT=1  # DO NOT SET IN PRODUCTION

# Optional: Enable stateless mode for containers
WORKSPACE_MCP_STATELESS_MODE=true
```

### Docker Deployment

```bash
# Build image
docker build -t workspace-mcp:latest .

# Run container
docker run -d \
  --name workspace-mcp \
  -p 8000:8000 \
  -e GOOGLE_OAUTH_CLIENT_ID="your-client-id" \
  -e GOOGLE_OAUTH_CLIENT_SECRET="your-secret" \
  -e MCP_ENABLE_OAUTH21=true \
  -e WORKSPACE_MCP_STATELESS_MODE=true \
  -e OAUTH_ALLOWED_ORIGINS="https://app.yourdomain.com" \
  workspace-mcp:latest \
  --transport streamable-http --tool-tier core
```

### Reverse Proxy (Nginx)

```nginx
server {
    listen 443 ssl http2;
    server_name api.yourdomain.com;

    ssl_certificate /path/to/cert.pem;
    ssl_certificate_key /path/to/key.pem;

    location / {
        proxy_pass http://localhost:8000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade $http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host $host;
        proxy_set_header X-Real-IP $remote_addr;
        proxy_set_header X-Forwarded-For $proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto $scheme;
        proxy_cache_bypass $http_upgrade;

        # Important for OAuth callbacks
        proxy_redirect off;
    }
}
```

### Cloud Platforms

#### Heroku

```bash
# Set environment variables
heroku config:set GOOGLE_OAUTH_CLIENT_ID="your-id"
heroku config:set GOOGLE_OAUTH_CLIENT_SECRET="your-secret"
heroku config:set MCP_ENABLE_OAUTH21=true
heroku config:set WORKSPACE_MCP_STATELESS_MODE=true

# Deploy
git push heroku main
```

#### Railway

Create `railway.json`:
```json
{
  "build": {
    "builder": "NIXPACKS"
  },
  "deploy": {
    "startCommand": "uv run main.py --transport streamable-http --tool-tier core",
    "healthcheckPath": "/health",
    "healthcheckTimeout": 100
  }
}
```

Set environment variables in Railway dashboard.

#### Render

Create `render.yaml`:
```yaml
services:
  - type: web
    name: workspace-mcp
    env: python
    buildCommand: "pip install uv && uv sync"
    startCommand: "uv run main.py --transport streamable-http --tool-tier core"
    healthCheckPath: /health
    envVars:
      - key: GOOGLE_OAUTH_CLIENT_ID
        sync: false
      - key: GOOGLE_OAUTH_CLIENT_SECRET
        sync: false
      - key: MCP_ENABLE_OAUTH21
        value: "true"
      - key: WORKSPACE_MCP_STATELESS_MODE
        value: "true"
```

## Security Considerations

### Development
- ✅ Use `OAUTHLIB_INSECURE_TRANSPORT=1` for localhost testing
- ✅ Use `http://localhost` for local development
- ✅ Keep credentials in `.env` (never commit to git)

### Production
- ❌ Never use `OAUTHLIB_INSECURE_TRANSPORT=1`
- ✅ Always use HTTPS
- ✅ Set strict `OAUTH_ALLOWED_ORIGINS`
- ✅ Use environment variables from platform secrets
- ✅ Enable `WORKSPACE_MCP_STATELESS_MODE=true` for containers
- ✅ Regularly rotate OAuth credentials
- ✅ Monitor OAuth usage in Google Cloud Console

## Troubleshooting

### CORS Errors

If you see CORS errors in browser console:

1. Check that your web app URL is in `OAUTH_ALLOWED_ORIGINS`
2. Verify `OAUTHLIB_INSECURE_TRANSPORT=1` is set for localhost
3. Check server logs for CORS configuration output

### OAuth Redirect Mismatch

Error: `redirect_uri_mismatch`

1. Ensure the redirect URI in your `.env` matches Google Cloud Console exactly
2. Check both HTTP/HTTPS protocol
3. Verify port numbers match
4. For production, use `WORKSPACE_EXTERNAL_URL`

### Authentication Failures

1. Verify OAuth credentials are correct
2. Check that required Google APIs are enabled
3. Ensure OAuth 2.1 is enabled: `MCP_ENABLE_OAUTH21=true`
4. Check server logs for detailed error messages

### Connection Issues

```bash
# Test server is running
curl http://localhost:8000/health

# Check MCP endpoint
curl http://localhost:8000/mcp/

# View server logs
uv run main.py --transport streamable-http --tool-tier core
```

## Available Tools by Tier

### Core Tier (--tool-tier core)
Essential tools for basic functionality:
- Gmail: search, read, send messages
- Drive: search, read, create files
- Calendar: list, create, modify events
- Docs: read, create, modify documents
- Sheets: read, create, modify spreadsheets
- And more...

### Extended Tier (--tool-tier extended)
Core + additional features:
- Gmail: threads, labels, drafts
- Drive: folder management
- Advanced search and batch operations

### Complete Tier (--tool-tier complete)
All available tools including:
- Comments management
- Publishing settings
- Administrative functions
- Advanced document operations

## Support

- GitHub Issues: https://github.com/taylorwilsdon/google_workspace_mcp/issues
- Documentation: https://github.com/taylorwilsdon/google_workspace_mcp#readme
- Website: https://workspacemcp.com

## License

MIT License - see LICENSE file for details.
