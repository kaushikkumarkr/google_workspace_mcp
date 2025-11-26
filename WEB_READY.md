# ✅ Web-Ready MCP Server

This Google Workspace MCP Server is now fully configured and optimized for web-based clients!

## 🎉 What's Been Updated

### 1. **Enhanced CORS Support** ✅
- Added explicit CORS middleware in `core/server.py`
- Configured to accept requests from any origin in development mode
- Supports custom CORS origins via `OAUTH_ALLOWED_ORIGINS` environment variable
- Full support for preflight OPTIONS requests

### 2. **Web-Optimized Configuration** ✅
- Created `.env.web` template with web-specific settings
- Pre-configured for OAuth 2.1 multi-user support
- Includes CORS and redirect URI configuration
- Development-friendly defaults for localhost testing

### 3. **Comprehensive Documentation** ✅
- Added `WEB_DEPLOYMENT.md` with complete web deployment guide
- Step-by-step setup instructions
- Production deployment examples (Docker, Nginx, Heroku, Railway, Render)
- Troubleshooting section for common issues

### 4. **Example Web Client** ✅
- Created `examples/web-client.html` - a working web interface
- Interactive testing interface with:
  - Server health monitoring
  - CORS testing
  - MCP connection testing
  - Tool listing and execution
  - Real-time activity logging
- Beautiful, modern UI
- No build step required - just open in browser!

### 5. **Quick Start Script** ✅
- Added `start-web.sh` for easy web mode deployment
- Automatic environment setup
- Configurable port and tool tier
- User-friendly output with visual feedback

### 6. **Tested and Verified** ✅
- Server successfully runs in HTTP mode
- Health endpoint verified: `http://localhost:8000/health`
- MCP endpoint operational: `http://localhost:8000/mcp`
- CORS middleware active and configured

## 🚀 Quick Start for Web

### Option 1: Using the Quick Start Script (Recommended)

```bash
# Make the script executable (if not already)
chmod +x start-web.sh

# Start the server with default settings
./start-web.sh

# Or with custom configuration
./start-web.sh --port 3000 --tier extended
```

### Option 2: Manual Start

```bash
# 1. Copy environment template
cp .env.web .env

# 2. Edit .env with your Google OAuth credentials
nano .env  # Add your GOOGLE_OAUTH_CLIENT_ID and GOOGLE_OAUTH_CLIENT_SECRET

# 3. Start the server
uv run main.py --transport streamable-http --tool-tier core

# Server will be available at http://localhost:8000
```

### Option 3: Test the Example Web Client

```bash
# 1. Start the server (using either method above)
./start-web.sh

# 2. Open the web client in your browser
open examples/web-client.html
# Or manually navigate to: file:///path/to/examples/web-client.html

# 3. Click "Check Server Health" to verify connection
```

## 📋 Server Endpoints

Once running, your server provides these endpoints:

| Endpoint | Purpose | Example |
|----------|---------|---------|
| `/health` | Health check | `curl http://localhost:8000/health` |
| `/mcp` | MCP protocol endpoint | Connect MCP clients here |
| `/oauth2/authorize` | OAuth 2.1 authorization | For web OAuth flow |
| `/oauth2/token` | OAuth 2.1 token exchange | For web OAuth flow |
| `/oauth2callback` | OAuth callback (legacy) | OAuth 2.0 redirect |

## 🌐 Web Client Integration

### Connecting from JavaScript

```javascript
const mcpClient = new MCPClient({
  serverUrl: 'http://localhost:8000/mcp',
  transport: 'http'
});

await mcpClient.connect();
const tools = await mcpClient.listTools();
```

### Connecting from React/Vue/Angular

```typescript
import { MCPClient } from '@modelcontextprotocol/client';

const client = new MCPClient({
  serverUrl: process.env.REACT_APP_MCP_URL || 'http://localhost:8000/mcp',
  transport: 'http'
});
```

## 🔧 Configuration Options

### Environment Variables for Web

```bash
# Required OAuth credentials
GOOGLE_OAUTH_CLIENT_ID="your-client-id"
GOOGLE_OAUTH_CLIENT_SECRET="your-client-secret"

# Enable OAuth 2.1 for web (recommended)
MCP_ENABLE_OAUTH21=true

# CORS - Add your web app URLs
OAUTH_ALLOWED_ORIGINS="http://localhost:3000,https://app.example.com"

# Development mode (localhost only)
OAUTHLIB_INSECURE_TRANSPORT=1

# Server configuration
WORKSPACE_MCP_PORT=8000
WORKSPACE_MCP_BASE_URI="http://localhost"

# Production: Use external URL for reverse proxy
# WORKSPACE_EXTERNAL_URL="https://api.yourdomain.com"
```

## 🔒 Google Cloud Console Setup

### For Web Applications

1. Go to [Google Cloud Console](https://console.cloud.google.com/)
2. Create/Select your project
3. Navigate to **APIs & Services → Credentials**
4. Click **Create Credentials → OAuth Client ID**
5. Select **Web Application** (important for web clients!)
6. Add Authorized redirect URIs:
   - Development: `http://localhost:8000/oauth2callback`
   - Production: `https://yourdomain.com/oauth2callback`
7. Add Authorized JavaScript origins (for CORS):
   - Development: `http://localhost:8000`
   - Your web app: `http://localhost:3000`
   - Production: `https://app.yourdomain.com`

## 📦 Production Deployment

### Docker

```bash
docker build -t workspace-mcp-web .
docker run -d -p 8000:8000 \
  -e GOOGLE_OAUTH_CLIENT_ID="your-id" \
  -e GOOGLE_OAUTH_CLIENT_SECRET="your-secret" \
  -e MCP_ENABLE_OAUTH21=true \
  -e OAUTH_ALLOWED_ORIGINS="https://app.yourdomain.com" \
  workspace-mcp-web \
  --transport streamable-http --tool-tier core
```

### Cloud Platforms

See `WEB_DEPLOYMENT.md` for detailed deployment guides for:
- Heroku
- Railway
- Render
- Google Cloud Run
- AWS ECS
- Nginx reverse proxy

## 🧪 Testing

### Test Server Health

```bash
curl http://localhost:8000/health
```

Expected response:
```json
{
  "status": "healthy",
  "service": "workspace-mcp",
  "version": "1.5.5",
  "transport": "streamable-http"
}
```

### Test CORS

```bash
curl -X OPTIONS http://localhost:8000/health -v
```

Should see `Access-Control-Allow-Origin` headers in response.

### Test MCP Protocol

```bash
curl -X POST http://localhost:8000/mcp \
  -H "Content-Type: application/json" \
  -H "Accept: application/json" \
  -d '{"jsonrpc":"2.0","method":"tools/list","params":{},"id":1}'
```

## 🎯 Available Tools

The server exposes 86 tools across 10 Google Workspace services:

- **Gmail** (10 tools) - Email management, search, send, labels
- **Google Drive** (5 tools) - File operations, search, create
- **Calendar** (5 tools) - Event management, scheduling
- **Docs** (14 tools) - Document creation and editing
- **Sheets** (8 tools) - Spreadsheet operations
- **Slides** (7 tools) - Presentation management
- **Forms** (5 tools) - Form creation and responses
- **Tasks** (10 tools) - Task management
- **Chat** (4 tools) - Google Chat messaging
- **Search** (3 tools) - Custom web search

Use tool tiers to control which tools are loaded:
- `core` - 29 essential tools
- `extended` - 45 tools (core + extras)
- `complete` - All 86 tools

## 📚 Documentation

| Document | Description |
|----------|-------------|
| `README.md` | Main project documentation |
| `WEB_DEPLOYMENT.md` | Comprehensive web deployment guide |
| `CLAUDE.md` | Developer guide for Claude Code |
| `WEB_READY.md` | This file - web readiness summary |
| `.env.web` | Web-optimized environment template |
| `examples/web-client.html` | Working web client example |

## 🆘 Troubleshooting

### CORS Errors

If you see CORS errors in the browser:
1. Verify `OAUTHLIB_INSECURE_TRANSPORT=1` is set for localhost
2. Add your web app URL to `OAUTH_ALLOWED_ORIGINS`
3. Check server logs for CORS configuration output

### OAuth Redirect Mismatch

1. Ensure redirect URI in `.env` matches Google Cloud Console exactly
2. Check HTTP vs HTTPS protocol
3. Verify port numbers match

### Server Not Starting

1. Check if port 8000 is already in use: `lsof -i :8000`
2. Verify OAuth credentials are set in `.env`
3. Check server logs for errors

### Connection Refused

1. Verify server is running: `curl http://localhost:8000/health`
2. Check firewall settings
3. Ensure you're using the correct port

## 🎊 Success Indicators

You'll know everything is working when:

- ✅ Health endpoint returns `{"status":"healthy"}`
- ✅ Web client HTML page loads without errors
- ✅ "Check Server Health" button shows green status
- ✅ No CORS errors in browser console
- ✅ Tools list populates in web interface
- ✅ OAuth flow completes successfully

## 📞 Support

- GitHub Issues: https://github.com/taylorwilsdon/google_workspace_mcp/issues
- Documentation: See files listed above
- Website: https://workspacemcp.com

## 🎉 You're All Set!

Your Google Workspace MCP Server is now fully web-ready and can be accessed from:
- Web browsers
- Web applications (React, Vue, Angular, etc.)
- Mobile web apps
- Progressive Web Apps (PWAs)
- Browser extensions
- Any HTTP client

Start building amazing integrations! 🚀
