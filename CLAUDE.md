# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a FastMCP-based Google Workspace MCP server that provides comprehensive integration with Google Workspace APIs (Gmail, Drive, Calendar, Docs, Sheets, Slides, Forms, Tasks, Chat, and Custom Search). It supports both single-user OAuth 2.0 and multi-user OAuth 2.1 authentication modes with bearer token support.

**Key Technologies:**
- FastMCP 2.12.5 for MCP server implementation
- Google API Python Client for Workspace API integration
- Python 3.10+ with asyncio patterns
- Transport modes: stdio (default) and streamable-http

## Development Commands

### Installation and Setup
```bash
# Install all dependencies including dev tools
uv sync --group dev

# Install only test dependencies
uv sync --group test
```

### Running the Server
```bash
# Default stdio mode (for MCP clients like Claude Desktop)
uv run main.py

# HTTP mode (for web interfaces and debugging)
uv run main.py --transport streamable-http

# Single-user mode (bypasses session mapping)
uv run main.py --single-user

# Load specific services only
uv run main.py --tools gmail drive calendar

# Use tool tiers (core/extended/complete)
uv run main.py --tool-tier core
uv run main.py --tool-tier extended --tools gmail docs
```

### Testing and Quality
```bash
# Run linter (same as pre-push git hook)
uv run ruff check .

# Run test suite
uv run pytest

# Check test coverage
uv run pytest --cov
```

### Docker Deployment
```bash
# Build container
docker build -t workspace-mcp .

# Run with HTTP transport
docker run -p 8000:8000 -v $(pwd):/app workspace-mcp --transport streamable-http

# Run with environment-based tool selection
docker run -e TOOL_TIER=core workspace-mcp
docker run -e TOOLS="gmail drive calendar" workspace-mcp
```

## Architecture

### Entry Points
- **main.py**: Standard entry point with CLI argument parsing, supports both stdio and HTTP transports
- **fastmcp_server.py**: FastMCP Cloud-compatible entry point that enforces OAuth 2.1 + stateless mode

### Core Module Structure
```
auth/               # Authentication system
  ├── google_auth.py             # Core Google OAuth implementation
  ├── service_decorator.py       # @require_google_service decorator for tools
  ├── oauth21_session_store.py   # OAuth 2.1 bearer token session management
  ├── oauth_config.py            # Centralized OAuth configuration
  ├── credential_store.py        # Abstract credential storage with file backend
  ├── external_oauth_provider.py # External OAuth provider for ya29.* tokens
  └── scopes.py                  # Centralized scope definitions and management

core/               # Server core and utilities
  ├── server.py                  # FastMCP server instance and HTTP configuration
  ├── tool_tiers.yaml           # Tool tier definitions (core/extended/complete)
  ├── tool_tier_loader.py       # Loads tools based on tier configuration
  ├── tool_registry.py          # Tool filtering and registration
  ├── comments.py               # Shared comment management system
  └── utils.py                  # Shared utilities

g{service}/         # Service-specific tool implementations
  ├── {service}_tools.py        # MCP tool definitions using @server.tool()
  ├── {service}_helpers.py      # Request builders and helpers
  └── managers/                 # Business logic for complex operations
```

### Authentication Flow

The authentication system uses a decorator-based approach with automatic service injection:

1. **Service Decorator Pattern**: Tools use `@require_google_service()` or `@require_multiple_services()` decorators
2. **Service Caching**: Authenticated Google API service objects are cached for 30 minutes to reduce auth overhead
3. **OAuth Detection**: Automatically detects OAuth 2.0 vs OAuth 2.1 based on environment configuration
4. **Transport Awareness**: OAuth callback handling adapts to stdio vs HTTP transport modes

**Key Authentication Files:**
- `auth/service_decorator.py` - Main decorator that handles service injection and caching
- `auth/google_auth.py` - Core OAuth flow implementation
- `auth/oauth21_session_store.py` - Bearer token session store for OAuth 2.1
- `auth/oauth_config.py` - Centralized OAuth configuration (reads env vars once)

### Tool Development Pattern

All tools follow this standard pattern:

```python
from auth.service_decorator import require_google_service
from core.server import server
from core.utils import handle_http_errors

@server.tool()
@handle_http_errors("tool_name", is_read_only=True, service_type="service")
@require_google_service("service_name", "scope_group_name")
async def tool_name(
    service: Any,  # Automatically injected by decorator
    user_google_email: str,
    param1: str,
    param2: int = 10
) -> str:
    """Tool description for MCP clients."""
    # Use asyncio.to_thread for blocking Google API calls
    result = await asyncio.to_thread(
        service.resource().method(param=param1).execute
    )
    return formatted_result
```

**For multiple services:**
```python
@require_multiple_services([
    {"service_type": "drive", "scopes": "drive_read", "param_name": "drive_service"},
    {"service_type": "docs", "scopes": "docs_read", "param_name": "docs_service"}
])
async def tool_name(drive_service, docs_service, user_google_email, ...):
    # Use both services
```

### Scope Management

Scopes are centrally defined in `auth/scopes.py` with logical groupings:

- **Scope Groups**: `SCOPE_GROUPS` dictionary maps short names (e.g., "gmail_read") to scope URLs
- **Service Scopes**: `get_service_scopes()` returns all scopes needed for a service
- **Dynamic Scopes**: `get_current_scopes()` returns only scopes for currently enabled services

### Tool Tiers System

Tools are organized into three progressive tiers defined in `core/tool_tiers.yaml`:

- **core**: Essential tools for basic functionality (minimal API usage)
- **extended**: Core + additional features (moderate API usage)
- **complete**: All available tools including advanced features

The tier system enables:
- Gradual feature adoption based on user needs
- API quota management
- Simplified deployment configurations

### OAuth 2.1 Multi-User Support

OAuth 2.1 mode enables bearer token authentication for multi-user scenarios:

**Architecture:**
- `FastMCP.GoogleProvider` handles OAuth flow and token management
- `MCPSessionMiddleware` extracts session info from requests
- `AuthInfoMiddleware` injects auth context into FastMCP context
- `OAuth21SessionStore` manages user sessions and token refresh

**Modes:**
- **Standard OAuth 2.1**: Full OAuth flow managed by FastMCP
- **External OAuth Provider**: Accepts ya29.* tokens from external auth systems
- **Stateless Mode**: No file system writes, memory-only credential storage

### Credential Storage

Abstract credential store pattern (`auth/credential_store.py`):
- `CredentialStore` base class defines interface
- `LocalDirectoryCredentialStore` implements file-based storage
- Configurable via `GOOGLE_MCP_CREDENTIALS_DIR` environment variable
- Supports multi-user credential management
- Automatic directory creation and permission handling

### HTTP Error Handling

The `@handle_http_errors` decorator provides consistent error handling:
- Automatically detects authentication failures
- Provides user-friendly error messages
- Includes retry suggestions
- Marks read-only vs write operations
- Service-specific error context

### Transport Modes

**stdio Mode (Default):**
- Standard MCP protocol over stdin/stdout
- Used by Claude Desktop and other MCP clients
- Minimal HTTP server started only for OAuth callback at `/oauth2callback`

**streamable-http Mode:**
- Full HTTP server with FastAPI/Starlette
- Supports web interfaces and debugging
- OAuth 2.1 provider integration
- Health check endpoint at `/health`
- Custom routes via `@server.custom_route()`

## Important Patterns

### Async Patterns
All tools are async and use `asyncio.to_thread()` to wrap blocking Google API calls. Never call Google API methods directly in async functions.

### Service Decorator Auto-Injection
The `service` parameter is automatically injected by decorators. Do not try to create service objects manually in tool functions.

### Error Messages
Return user-friendly string messages. The `@handle_http_errors` decorator will catch API errors and format them appropriately.

### Logging
Use structured logging with service context:
```python
logger.info(f"[tool_name] Email={user_google_email}, Param={value}")
```

### Credential Check
Always check credentials are configured before OAuth operations using `check_client_secrets()` from `auth.google_auth`.

## Environment Variables

**Required for OAuth:**
- `GOOGLE_OAUTH_CLIENT_ID` - OAuth client ID
- `GOOGLE_OAUTH_CLIENT_SECRET` - OAuth client secret
- `OAUTHLIB_INSECURE_TRANSPORT=1` - Required for development (http:// localhost)

**Optional Configuration:**
- `USER_GOOGLE_EMAIL` - Default email for single-user mode
- `MCP_SINGLE_USER_MODE=1` - Enable single-user mode (bypasses session mapping)
- `MCP_ENABLE_OAUTH21=true` - Enable OAuth 2.1 multi-user support
- `WORKSPACE_MCP_STATELESS_MODE=true` - Enable stateless mode (requires OAuth 2.1)
- `EXTERNAL_OAUTH21_PROVIDER=true` - Use external OAuth provider mode
- `WORKSPACE_MCP_BASE_URI` - Base URI (default: http://localhost)
- `WORKSPACE_MCP_PORT` - Server port (default: 8000)
- `WORKSPACE_EXTERNAL_URL` - External URL for reverse proxy setups
- `GOOGLE_MCP_CREDENTIALS_DIR` - Custom credentials directory

**Custom Search (Optional):**
- `GOOGLE_PSE_API_KEY` - Custom Search API key
- `GOOGLE_PSE_ENGINE_ID` - Search engine ID

## Code Quality

**Linting:** Ruff is configured in `pyproject.toml` and runs automatically on pre-push git hooks. Run `uv run ruff check .` locally before committing.

**Testing:** pytest with async support via pytest-asyncio. Tests should be added to the `tests/` directory (currently not present in codebase).

## Key Constraints

- **No Unicode in Logging**: Use ASCII-safe logging due to Windows compatibility (`SafeEnhancedFormatter` in `core/log_formatter.py`)
- **Credential Security**: Never commit `.env`, `client_secret.json`, or `.credentials/` directory
- **Stateless Mode Restrictions**: Cannot use with single-user mode; requires OAuth 2.1
- **Service Caching TTL**: 30 minutes (defined in `auth/service_decorator.py`)
- **Gmail Batch Size**: 25 messages per batch operation
- **Transport-Specific Features**: Some features only available in HTTP mode (OAuth 2.1, health checks, custom routes)

## Adding New Tools

1. Create tool file in appropriate `g{service}/` directory
2. Use `@server.tool()` decorator from `core/server.py`
3. Add `@handle_http_errors()` for error handling
4. Add `@require_google_service()` or `@require_multiple_services()` for auth
5. Add tool to appropriate tier in `core/tool_tiers.yaml`
6. Update scope imports in tool file if using new scopes
7. Import tool module in `main.py` and `fastmcp_server.py` tool_imports dictionary

## Deployment Notes

**Docker:** Use the provided Dockerfile. It supports both stdio and HTTP modes via command arguments.

**FastMCP Cloud:** Use `fastmcp_server.py` as entry point - it enforces OAuth 2.1 + stateless mode automatically.

**Reverse Proxy:** Set `WORKSPACE_EXTERNAL_URL` to your public URL. The server will construct OAuth URLs using this for callbacks.

**Production:** Always use HTTPS, valid OAuth credentials, and consider OAuth 2.1 for multi-user scenarios.
