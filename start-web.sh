#!/bin/bash

# Google Workspace MCP Server - Web Mode Quick Start
# This script starts the MCP server optimized for web clients

set -e

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${BLUE}   Google Workspace MCP Server - Web Mode${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""

# Check if .env file exists
if [ ! -f .env ]; then
    echo -e "${YELLOW}⚠️  No .env file found${NC}"
    echo -e "${GREEN}Creating .env from template...${NC}"

    if [ -f .env.web ]; then
        cp .env.web .env
        echo -e "${GREEN}✓ Created .env from .env.web template${NC}"
        echo -e "${YELLOW}⚠️  IMPORTANT: Edit .env and add your Google OAuth credentials!${NC}"
        echo ""
        echo -e "Required settings:"
        echo -e "  - GOOGLE_OAUTH_CLIENT_ID"
        echo -e "  - GOOGLE_OAUTH_CLIENT_SECRET"
        echo ""
        read -p "Press Enter after configuring .env, or Ctrl+C to exit..."
    else
        echo -e "${RED}✗ .env.web template not found${NC}"
        exit 1
    fi
fi

# Check if credentials are configured
if ! grep -q "your-client-id" .env 2>/dev/null; then
    echo -e "${GREEN}✓ .env file configured${NC}"
else
    echo -e "${YELLOW}⚠️  WARNING: .env still contains placeholder values${NC}"
    echo -e "${YELLOW}   Update GOOGLE_OAUTH_CLIENT_ID and GOOGLE_OAUTH_CLIENT_SECRET${NC}"
    echo ""
fi

# Check if uv is installed
if ! command -v uv &> /dev/null; then
    echo -e "${RED}✗ uv not found${NC}"
    echo -e "Install uv first: ${BLUE}curl -LsSf https://astral.sh/uv/install.sh | sh${NC}"
    exit 1
fi

echo -e "${GREEN}✓ uv found${NC}"

# Sync dependencies
echo ""
echo -e "${BLUE}Installing dependencies...${NC}"
uv sync

# Parse command line arguments
PORT="${PORT:-8000}"
TIER="${TIER:-core}"
TOOLS=""

while [[ $# -gt 0 ]]; do
    case $1 in
        --port)
            PORT="$2"
            shift 2
            ;;
        --tier)
            TIER="$2"
            shift 2
            ;;
        --tools)
            TOOLS="$2"
            shift 2
            ;;
        --help)
            echo ""
            echo "Usage: ./start-web.sh [OPTIONS]"
            echo ""
            echo "Options:"
            echo "  --port PORT      Set server port (default: 8000)"
            echo "  --tier TIER      Set tool tier: core, extended, complete (default: core)"
            echo "  --tools TOOLS    Specify tools: 'gmail drive calendar' (optional)"
            echo "  --help           Show this help message"
            echo ""
            exit 0
            ;;
        *)
            echo -e "${RED}Unknown option: $1${NC}"
            echo "Use --help for usage information"
            exit 1
            ;;
    esac
done

# Export port for the application
export WORKSPACE_MCP_PORT="$PORT"

# Build the command
CMD="uv run main.py --transport streamable-http --tool-tier $TIER"

if [ -n "$TOOLS" ]; then
    CMD="$CMD --tools $TOOLS"
fi

# Display configuration
echo ""
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo -e "${GREEN}Starting server with configuration:${NC}"
echo -e "  Port:       ${BLUE}$PORT${NC}"
echo -e "  Tool Tier:  ${BLUE}$TIER${NC}"
if [ -n "$TOOLS" ]; then
    echo -e "  Tools:      ${BLUE}$TOOLS${NC}"
fi
echo -e "  URL:        ${BLUE}http://localhost:$PORT${NC}"
echo -e "  MCP URL:    ${BLUE}http://localhost:$PORT/mcp/${NC}"
echo -e "  Health:     ${BLUE}http://localhost:$PORT/health${NC}"
echo -e "${BLUE}═══════════════════════════════════════════════════════${NC}"
echo ""
echo -e "${GREEN}📱 Open the web client:${NC}"
echo -e "   ${BLUE}open examples/web-client.html${NC}"
echo ""
echo -e "${YELLOW}Press Ctrl+C to stop the server${NC}"
echo ""

# Start the server
$CMD
