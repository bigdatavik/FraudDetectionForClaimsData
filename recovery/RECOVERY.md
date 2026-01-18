# App Recovery Guide

## When to Use This Guide

Use this guide if:
- ✅ Someone manually deleted the app from Databricks UI
- ✅ You get `Error: App with name frauddetection-{env} does not exist or is deleted`
- ✅ Bundle deployment fails with "failed to read app"
- ✅ Your data/catalog still exists but app is gone

## Quick Recovery (1 Command)

```bash
# Automated recovery script
./recover_deleted_app.sh dev
```

**Time:** 3-5 minutes  
**What it does:** Everything automatically (see details below)

---

## What the Recovery Script Does

### Step-by-Step Process:

1. **Cleans Local State**
   - Removes `.databricks/` folder
   - Clears cached Terraform state

2. **Cleans Remote State**
   - Removes bundle files from Databricks workspace
   - Path: `/Workspace/Users/{user}/.bundle/fraud_detection_claims`

3. **Resets Bundle State**
   - Temporarily removes app from `databricks.yml`
   - Deploys bundle (jobs only)
   - Restores `databricks.yml`

4. **Creates App Fresh**
   - Uses `databricks apps create` CLI command
   - Gets new service principal ID

5. **Grants Permissions**
   - Runs `./grant_permissions.sh`
   - Grants catalog, schema, warehouse, functions access

6. **Deploys Source Code**
   - Runs `./deploy_app_source.sh`
   - Deploys Streamlit app

7. **Verifies Success**
   - Checks app status
   - Displays app URL

---

## Manual Recovery (Step by Step)

If the script fails or you want to understand each step:

### Step 1: Clean State

```bash
# Remove local state
rm -rf .databricks/

# Remove remote state
databricks workspace delete /Workspace/Users/{your-email}/.bundle/fraud_detection_claims --profile DEFAULT_azure --recursive
```

### Step 2: Backup and Modify databricks.yml

```bash
# Backup
cp databricks.yml databricks.yml.backup

# Comment out apps section (lines 170-175)
# Edit databricks.yml and comment these lines:
#   apps:
#     fraud-detection-app:
#       name: frauddetection-${var.environment}
#       description: "AI-Powered Fraud Detection - ${var.environment}"
#       source_code_path: ./app
```

### Step 3: Deploy Bundle (Without App)

```bash
# Generate config
python generate_app_yaml.py dev

# Deploy bundle (resets state)
databricks bundle deploy --target dev --profile DEFAULT_azure
```

### Step 4: Restore databricks.yml

```bash
# Restore original file
mv databricks.yml.backup databricks.yml
```

### Step 5: Create App Manually

```bash
# Create app
databricks apps create frauddetection-dev \
  --description "AI-Powered Fraud Detection - dev" \
  --profile DEFAULT_azure

# Wait for initialization
sleep 10
```

### Step 6: Grant Permissions

```bash
./grant_permissions.sh dev
```

### Step 7: Deploy App Source

```bash
./deploy_app_source.sh dev
```

### Step 8: Verify

```bash
# Check app status
databricks apps get frauddetection-dev --profile DEFAULT_azure

# Get app URL
databricks apps get frauddetection-dev --profile DEFAULT_azure | grep url
```

---

## Why This Happens

**The Problem:**
- Databricks Asset Bundles use Terraform under the hood
- Terraform keeps state of what resources exist
- State is stored locally (`.databricks/`) and remotely (`/Workspace/.../state.json`)
- When someone deletes an app manually:
  - State says: "App exists with ID xyz"
  - Reality says: "App doesn't exist"
  - Bundle fails with state mismatch error

**The Solution:**
- Break the state deadlock by:
  1. Removing all state files
  2. Temporarily removing app from bundle definition
  3. Deploying bundle (resets state)
  4. Creating app fresh (new ID, new service principal)

---

## Troubleshooting

### Issue: "Permission denied" when cleaning remote state

**Solution:**
```bash
# Try without recursive flag
databricks workspace delete /Workspace/Users/{your-email}/.bundle/fraud_detection_claims --profile DEFAULT_azure
```

Or delete manually from Databricks UI:
1. Go to Workspace → Users → {your-email} → .bundle
2. Right-click → Delete `fraud_detection_claims` folder

---

### Issue: "App already exists" when creating fresh

**Solution:**
```bash
# Check if app exists
databricks apps list --profile DEFAULT_azure | grep frauddetection-dev

# If it exists, you don't need recovery! Just grant permissions:
./grant_permissions.sh dev
./deploy_app_source.sh dev
```

---

### Issue: Grant permissions fails

**Solution:**
```bash
# Verify app exists
databricks apps get frauddetection-dev --profile DEFAULT_azure

# If app doesn't exist, run recovery script again
./recover_deleted_app.sh dev
```

---

### Issue: Recovery script hangs

**Solution:**
```bash
# Kill the script (Ctrl+C)

# Check what step failed
ls -la .databricks/          # Should be empty
cat databricks.yml | grep apps  # Should be present (not commented)

# Run manual recovery steps starting from failed step
```

---

## Prevention

To prevent manual deletion issues:

### 1. Use Scripts Only

```bash
# ✅ CORRECT: Use cleanup script
./cleanup_all.sh dev

# ❌ WRONG: Manual deletion via UI
# Don't manually delete app from Databricks UI
```

### 2. Document for Team

Add to your team docs:
```
⚠️  NEVER manually delete apps from Databricks UI!
Always use: ./cleanup_all.sh <environment>
```

### 3. Set Up Access Controls

Limit who can delete apps:
- Only DevOps team should have app deletion rights
- Use RBAC to control permissions

---

## What Gets Preserved During Recovery

✅ **These are NOT deleted:**
- Unity Catalog (`fraud_detection_dev`)
- All tables (`claims_data`, `fraud_analysis`, etc.)
- UC Functions (`fraud_classify`, `fraud_extract_indicators`, etc.)
- Vector Search index
- Genie Space
- All your data

❌ **Only these are recreated:**
- App infrastructure
- Service principal (gets new ID)
- App permissions (re-granted)

---

## Recovery Time Estimates

| Method | Time | Difficulty |
|--------|------|------------|
| **Automated Script** | 3-5 min | Easy ⭐ |
| **Manual Steps** | 10-15 min | Medium ⭐⭐ |
| **Full Redeployment** | 8-10 min | Easy ⭐ |

---

## Related Scripts

- `./recover_deleted_app.sh` - Automated recovery (THIS GUIDE)
- `./cleanup_all.sh` - Complete cleanup (proper way to delete everything)
- `./deploy_with_config.sh` - Full deployment from scratch
- `./grant_permissions.sh` - Grant service principal permissions
- `./deploy_app_source.sh` - Deploy Streamlit app source code

---

## Contact

If recovery fails after trying all steps:
1. Check logs in `.databricks/` folder
2. Run with debug: `databricks bundle deploy --target dev --debug`
3. Check Databricks workspace for error messages
4. Review this guide's troubleshooting section

---

**Built with ❤️ for the FraudDetectionForClaimsData project**
