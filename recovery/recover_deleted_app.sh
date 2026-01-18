#!/bin/bash
# recover_deleted_app.sh - Recover from manually deleted Databricks app
# 
# This script fixes the state mismatch when someone deletes an app manually
# but the bundle still thinks it exists.
#
# Usage:
#   ./recover_deleted_app.sh <environment>
#
# Examples:
#   ./recover_deleted_app.sh dev
#   ./recover_deleted_app.sh staging
#   ./recover_deleted_app.sh prod

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Check arguments
if [ $# -eq 0 ]; then
    echo -e "${RED}Error: Environment parameter required${NC}"
    echo "Usage: ./recover_deleted_app.sh <environment>"
    echo "Example: ./recover_deleted_app.sh dev"
    exit 1
fi

ENVIRONMENT=$1

echo "========================================================================"
echo -e "${BLUE}🔧 RECOVERING DELETED APP - ${ENVIRONMENT}${NC}"
echo "========================================================================"
echo ""
echo "This script will:"
echo "  1. Clean bundle state (local and remote)"
echo "  2. Temporarily remove app from bundle"
echo "  3. Reset Terraform state"
echo "  4. Create app fresh"
echo "  5. Grant all permissions"
echo "  6. Deploy app source code"
echo ""
echo -e "${YELLOW}⏱️  Estimated time: 3-5 minutes${NC}"
echo ""

# Check if config.yaml exists
if [ ! -f "config.yaml" ]; then
    echo -e "${RED}❌ ERROR: config.yaml not found!${NC}"
    exit 1
fi

# Load config from config.yaml
echo "📝 Loading configuration from config.yaml..."
eval $(python3 -c "
import yaml
import sys
try:
    with open('config.yaml', 'r') as f:
        config = yaml.safe_load(f)
    env = config['environments']['$ENVIRONMENT']
    print(f\"PROFILE='{env['profile']}'\")
    print(f\"CATALOG='{env['catalog']}'\")
    print(f\"APP_NAME='{env['app_name']}'\")
    print(f\"WORKSPACE_HOST='{env['workspace_host']}'\")
except Exception as e:
    print(f'echo \"ERROR: {str(e)}\"', file=sys.stderr)
    sys.exit(1)
")

if [ -z "$APP_NAME" ]; then
    echo -e "${RED}❌ ERROR: Could not load configuration${NC}"
    exit 1
fi

echo -e "${GREEN}✅ Configuration loaded${NC}"
echo "   Profile: $PROFILE"
echo "   Catalog: $CATALOG"
echo "   App: $APP_NAME"
echo ""

# Step 1: Clean local bundle state
echo "========================================================================
Step 1/7: Cleaning local bundle state
========================================================================"
if [ -d ".databricks" ]; then
    rm -rf .databricks/
    echo -e "${GREEN}✅ Removed .databricks/ folder${NC}"
else
    echo -e "${YELLOW}ℹ️  .databricks/ folder doesn't exist (already clean)${NC}"
fi
echo ""

# Step 2: Clean remote bundle state
echo "========================================================================
Step 2/7: Cleaning remote bundle state
========================================================================"
USER_EMAIL=$(databricks current-user me --profile ${PROFILE} --output json 2>/dev/null | python3 -c "import sys, json; print(json.load(sys.stdin)['userName'])" 2>&1)

if [ $? -eq 0 ] && [ -n "$USER_EMAIL" ]; then
    REMOTE_PATH="/Workspace/Users/${USER_EMAIL}/.bundle/fraud_detection_claims"
    echo "Removing remote bundle files: ${REMOTE_PATH}"
    databricks workspace delete ${REMOTE_PATH} --profile ${PROFILE} --recursive 2>/dev/null || true
    echo -e "${GREEN}✅ Remote bundle state cleaned${NC}"
else
    echo -e "${YELLOW}⚠️  Could not determine user, skipping remote cleanup${NC}"
fi
echo ""

# Step 3: Backup databricks.yml and comment out app
echo "========================================================================
Step 3/7: Temporarily removing app from bundle
========================================================================"
if [ ! -f "databricks.yml.backup" ]; then
    cp databricks.yml databricks.yml.backup
    echo -e "${GREEN}✅ Backed up databricks.yml${NC}"
fi

# Comment out the apps section
python3 -c "
import re
with open('databricks.yml', 'r') as f:
    content = f.read()

# Comment out apps section
content = re.sub(
    r'(  apps:\n(?:.*\n){0,10})',
    lambda m: '  # TEMPORARILY COMMENTED - Recovering from deletion\n' + 
              '\n'.join('  # ' + line for line in m.group(0).split('\n') if line) + '\n',
    content
)

with open('databricks.yml', 'w') as f:
    f.write(content)
print('✅ Commented out apps section')
"
echo ""

# Step 4: Deploy bundle without app (reset state)
echo "========================================================================
Step 4/7: Deploying bundle to reset state
========================================================================"
databricks bundle deploy --target ${ENVIRONMENT} --profile ${PROFILE}
echo -e "${GREEN}✅ Bundle deployed (without app)${NC}"
echo ""

# Step 5: Restore databricks.yml
echo "========================================================================
Step 5/7: Restoring databricks.yml
========================================================================"
if [ -f "databricks.yml.backup" ]; then
    mv databricks.yml.backup databricks.yml
    echo -e "${GREEN}✅ Restored databricks.yml${NC}"
fi
echo ""

# Step 6: Create app manually
echo "========================================================================
Step 6/7: Creating app fresh
========================================================================"
echo "Creating app: ${APP_NAME}"

APP_JSON=$(databricks apps create ${APP_NAME} \
    --description "AI-Powered Fraud Detection - ${ENVIRONMENT}" \
    --profile ${PROFILE} \
    --output json 2>&1)

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ App created successfully${NC}"
    echo ""
    echo "App details:"
    echo "$APP_JSON" | python3 -c "
import sys, json
data = json.load(sys.stdin)
print(f\"  Name: {data.get('name', 'N/A')}\")
print(f\"  Service Principal: {data.get('service_principal_client_id', 'N/A')}\")
print(f\"  URL: {data.get('url', 'N/A')}\")
"
else
    echo -e "${RED}❌ Failed to create app${NC}"
    echo "$APP_JSON"
    exit 1
fi
echo ""

# Wait for app to initialize
echo "⏳ Waiting 10 seconds for app to initialize..."
sleep 10
echo ""

# Step 7: Grant permissions
echo "========================================================================
Step 7/7: Granting permissions
========================================================================"
./grant_permissions.sh ${ENVIRONMENT}
echo ""

# Step 8: Deploy app source code
echo "========================================================================
Step 8/7: Deploying app source code
========================================================================"
./deploy_app_source.sh ${ENVIRONMENT}
echo ""

# Final status
echo "========================================================================"
echo -e "${GREEN}✅ APP RECOVERY COMPLETE!${NC}"
echo "========================================================================"
echo ""
echo "Summary:"
echo "  ✅ Bundle state cleaned"
echo "  ✅ App created: ${APP_NAME}"
echo "  ✅ Permissions granted"
echo "  ✅ Source code deployed"
echo ""
echo "🌐 Access your app at:"
APP_URL=$(databricks apps get ${APP_NAME} --profile ${PROFILE} --output json 2>/dev/null | python3 -c "import sys, json; print(json.load(sys.stdin).get('url', 'N/A'))" 2>&1)
echo "   ${APP_URL}"
echo ""
echo "💡 Next steps:"
echo "   1. Wait 30-60 seconds for app to fully start"
echo "   2. Open the app URL in your browser"
echo "   3. Test the fraud detection functionality"
echo ""
echo "========================================================================"
