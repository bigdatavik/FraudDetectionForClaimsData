#!/bin/bash
# check_status.sh - Quick health check for fraud detection system
#
# Usage: ./check_status.sh <environment>
# Example: ./check_status.sh dev

set -e

# Colors
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

ENVIRONMENT=${1:-dev}

# Load config
if [ ! -f "config.yaml" ]; then
    echo -e "${RED}❌ config.yaml not found${NC}"
    exit 1
fi

eval $(python3 -c "
import yaml
try:
    with open('config.yaml', 'r') as f:
        config = yaml.safe_load(f)
    env = config['environments']['$ENVIRONMENT']
    print(f\"PROFILE='{env['profile']}'\")
    print(f\"CATALOG='{env['catalog']}'\")
    print(f\"SCHEMA='{env['schema']}'\")
    print(f\"APP_NAME='{env['app_name']}'\")
except Exception as e:
    print(f'echo ERROR: {e}', file=sys.stderr)
    sys.exit(1)
")

echo "========================================================================"
echo -e "${BLUE}🔍 FRAUD DETECTION SYSTEM STATUS - ${ENVIRONMENT}${NC}"
echo "========================================================================"
echo ""

# Check App
echo "1️⃣  Checking App Status..."
APP_STATUS=$(databricks apps get ${APP_NAME} --profile ${PROFILE} --output json 2>&1)
if [ $? -eq 0 ]; then
    APP_STATE=$(echo "$APP_STATUS" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data.get('compute_status', {}).get('state', 'UNKNOWN'))" 2>/dev/null || echo "UNKNOWN")
    APP_URL=$(echo "$APP_STATUS" | python3 -c "import sys, json; data=json.load(sys.stdin); print(data.get('url', 'N/A'))" 2>/dev/null || echo "N/A")
    
    if [ "$APP_STATE" = "ACTIVE" ]; then
        echo -e "   ${GREEN}✅ App: ${APP_NAME} - ${APP_STATE}${NC}"
        echo -e "   ${GREEN}   URL: ${APP_URL}${NC}"
    else
        echo -e "   ${YELLOW}⚠️  App: ${APP_NAME} - ${APP_STATE}${NC}"
        echo -e "   ${YELLOW}   URL: ${APP_URL}${NC}"
    fi
else
    echo -e "   ${RED}❌ App: ${APP_NAME} - NOT FOUND${NC}"
    echo -e "   ${RED}   Run: ./recover_deleted_app.sh ${ENVIRONMENT}${NC}"
fi
echo ""

# Check Catalog
echo "2️⃣  Checking Catalog..."
CATALOG_CHECK=$(databricks catalogs get ${CATALOG} --profile ${PROFILE} 2>&1)
if [ $? -eq 0 ]; then
    echo -e "   ${GREEN}✅ Catalog: ${CATALOG}${NC}"
else
    echo -e "   ${RED}❌ Catalog: ${CATALOG} - NOT FOUND${NC}"
    echo -e "   ${RED}   Run: ./deploy_with_config.sh ${ENVIRONMENT}${NC}"
fi
echo ""

# Check Tables
echo "3️⃣  Checking Tables..."
TABLES=$(databricks tables list --catalog-name ${CATALOG} --schema-name ${SCHEMA} --profile ${PROFILE} --output json 2>&1)
if [ $? -eq 0 ]; then
    TABLE_COUNT=$(echo "$TABLES" | python3 -c "import sys, json; data=json.load(sys.stdin); print(len(data.get('tables', [])))" 2>/dev/null || echo "0")
    echo -e "   ${GREEN}✅ Schema: ${CATALOG}.${SCHEMA} (${TABLE_COUNT} tables)${NC}"
    
    # Check key tables
    for table in "claims_data" "fraud_cases_kb" "config_genie"; do
        if echo "$TABLES" | grep -q "\"name\":\"${table}\""; then
            echo -e "   ${GREEN}   ✅ ${table}${NC}"
        else
            echo -e "   ${YELLOW}   ⚠️  ${table} - MISSING${NC}"
        fi
    done
else
    echo -e "   ${RED}❌ Schema: ${CATALOG}.${SCHEMA} - NOT FOUND${NC}"
fi
echo ""

# Check UC Functions
echo "4️⃣  Checking UC Functions..."
for func in "fraud_classify" "fraud_extract_indicators" "fraud_generate_explanation"; do
    FUNC_CHECK=$(databricks functions get ${CATALOG}.${SCHEMA}.${func} --profile ${PROFILE} 2>&1)
    if [ $? -eq 0 ]; then
        echo -e "   ${GREEN}✅ ${func}${NC}"
    else
        echo -e "   ${YELLOW}⚠️  ${func} - MISSING${NC}"
    fi
done
echo ""

# Summary
echo "========================================================================"
echo -e "${BLUE}📊 SUMMARY${NC}"
echo "========================================================================"
echo ""

if echo "$APP_STATUS" | grep -q "ACTIVE" && [ $? -eq 0 ]; then
    echo -e "${GREEN}✅ System Status: HEALTHY${NC}"
    echo ""
    echo "Your fraud detection system is running!"
    echo ""
    echo "Next steps:"
    echo "  • Open app: ${APP_URL}"
    echo "  • Test claim analysis"
    echo "  • Check logs if needed"
else
    echo -e "${YELLOW}⚠️  System Status: NEEDS ATTENTION${NC}"
    echo ""
    echo "Recommended actions:"
    if echo "$APP_STATUS" | grep -q "does not exist"; then
        echo "  • Run: ./recover_deleted_app.sh ${ENVIRONMENT}"
    elif echo "$APP_STATUS" | grep -q "UNAVAILABLE"; then
        echo "  • Run: ./deploy_app_source.sh ${ENVIRONMENT}"
    else
        echo "  • Run: ./deploy_with_config.sh ${ENVIRONMENT}"
    fi
fi

echo ""
echo "========================================================================"
