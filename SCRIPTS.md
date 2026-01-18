# Scripts Quick Reference

## Deployment Scripts

### `./deploy_with_config.sh <env>`
**Purpose**: One-command full deployment  
**Time**: 6-8 minutes  
**Use when**: Fresh deployment or after major changes

```bash
./deploy_with_config.sh dev      # Deploy to dev
./deploy_with_config.sh staging  # Deploy to staging
./deploy_with_config.sh prod     # Deploy to prod
```

**What it does:**
1. Updates notebook versions
2. Generates `app.yaml` from `config.yaml`
3. Deploys bundle (jobs + app)
4. Runs setup notebooks
5. Grants permissions
6. Deploys app source code

---

### `./deploy_app_source.sh <env>`
**Purpose**: Deploy just the Streamlit app source code  
**Time**: 30 seconds  
**Use when**: You changed app code only

```bash
./deploy_app_source.sh dev
```

**What it does:**
- Deploys `app/` folder to Databricks
- Restarts app with new code

---

## Maintenance Scripts

### `./grant_permissions.sh <env>`
**Purpose**: Grant service principal permissions  
**Time**: 10 seconds  
**Use when**: Permissions are missing or after app recreation

```bash
./grant_permissions.sh dev
```

**What it does:**
- Grants catalog access
- Grants schema access
- Grants warehouse access
- Grants UC function execution
- Grants vector index access

---

### `./cleanup_all.sh <env>`
**Purpose**: Complete cleanup of all resources  
**Time**: 1-2 minutes  
**Use when**: Starting fresh or testing full deployment

```bash
./cleanup_all.sh dev                       # Interactive (asks confirmation)
./cleanup_all.sh dev --skip-confirmation   # No prompts (for automation)
```

**What it deletes:**
- Databricks app
- Genie Space
- Unity Catalog (CASCADE - deletes all tables, functions, indexes)
- Local bundle state
- Remote workspace files

⚠️ **WARNING**: This is destructive! All data will be deleted.

---

## Recovery Scripts

### `./recover_deleted_app.sh <env>` ⭐ NEW!
**Purpose**: Recover from manually deleted app  
**Time**: 3-5 minutes  
**Use when**: Someone deleted the app from UI and bundle deployment fails

```bash
./recover_deleted_app.sh dev
```

**What it does:**
1. Cleans bundle state (local + remote)
2. Resets Terraform state
3. Creates app fresh
4. Grants permissions
5. Deploys source code

**See also**: [RECOVERY.md](RECOVERY.md) for full guide

---

## Utility Scripts

### `python generate_app_yaml.py <env>`
**Purpose**: Generate `app/app.yaml` from `config.yaml`  
**Time**: Instant  
**Use when**: You changed `config.yaml` values

```bash
python generate_app_yaml.py dev      # Generate for dev
python generate_app_yaml.py staging  # Generate for staging
python generate_app_yaml.py prod     # Generate for prod
```

**What it does:**
- Reads `config.yaml`
- Generates `app/app.yaml` with environment variables
- App uses `os.getenv()` to read values

---

### `python update_notebook_version.py`
**Purpose**: Update version numbers and dates in notebooks  
**Time**: Instant  
**Use when**: Automatically run by `deploy_with_config.sh`

```bash
python update_notebook_version.py --use-git
```

**What it does:**
- Increments version in all notebooks
- Updates "Last Updated" dates
- Uses git commit count for version

---

### `./test_protection.sh`
**Purpose**: Verify no template placeholders in code  
**Time**: Instant  
**Use when**: Before committing changes

```bash
./test_protection.sh
```

**What it checks:**
- No `your_project_name` placeholders
- No `XXXXXXXXX` in URLs
- No `YOUR_WAREHOUSE_ID` placeholders
- No `CUSTOMIZE:` comments

---

## Common Workflows

### 🚀 **Initial Deployment**
```bash
# 1. Configure
vim config.yaml

# 2. Deploy everything
./deploy_with_config.sh dev
```

---

### 📝 **Change App Code Only**
```bash
# 1. Edit app files
vim app/app_databricks.py

# 2. Deploy just the app
./deploy_app_source.sh dev
```

---

### ⚙️ **Change Configuration**
```bash
# 1. Edit config
vim config.yaml

# 2. Regenerate app.yaml
python generate_app_yaml.py dev

# 3. Redeploy
databricks bundle deploy --target dev --profile DEFAULT_azure
./deploy_app_source.sh dev
```

---

### 🔧 **App Was Deleted Manually**
```bash
# One command fixes everything
./recover_deleted_app.sh dev
```

---

### 🧹 **Start Fresh (Testing)**
```bash
# 1. Clean everything
./cleanup_all.sh dev --skip-confirmation

# 2. Deploy fresh
./deploy_with_config.sh dev
```

---

### 🔒 **Fix Permissions Only**
```bash
./grant_permissions.sh dev
```

---

## Environment Variables

Set these in your shell for convenience:

```bash
# Add to ~/.zshrc or ~/.bashrc
export FRAUD_ENV=dev
export DATABRICKS_PROFILE=DEFAULT_azure

# Now you can run without specifying environment
./deploy_with_config.sh $FRAUD_ENV
./grant_permissions.sh $FRAUD_ENV
```

---

## Troubleshooting Scripts

| Error | Script to Use | Time |
|-------|---------------|------|
| "App deleted" state mismatch | `./recover_deleted_app.sh dev` | 3-5 min |
| Permission denied | `./grant_permissions.sh dev` | 10 sec |
| App shows no source code | `./deploy_app_source.sh dev` | 30 sec |
| Need fresh start | `./cleanup_all.sh dev && ./deploy_with_config.sh dev` | 8-10 min |

---

## Script Locations

```
FraudDetectionForClaimsData/
├── deploy_with_config.sh      # ⭐ Main deployment
├── deploy_app_source.sh        # Deploy app code
├── grant_permissions.sh        # Grant permissions
├── cleanup_all.sh              # Delete everything
├── recover_deleted_app.sh      # ⭐ NEW: Recover deleted app
├── generate_app_yaml.py        # Generate app config
├── update_notebook_version.py  # Update versions
└── test_protection.sh          # Verify no placeholders
```

---

## Pro Tips 💡

1. **Always use scripts** - Don't manually delete resources from UI
2. **Test in dev first** - Always test changes in dev before prod
3. **Use recovery script** - If someone deletes app, use `recover_deleted_app.sh`
4. **Keep config.yaml updated** - Single source of truth
5. **Check status before deploy** - Run `databricks apps get frauddetection-dev`

---

## Help

- **Full documentation**: [README.md](README.md)
- **Recovery guide**: [RECOVERY.md](RECOVERY.md)
- **Architecture**: [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- **Troubleshooting**: [docs/TROUBLESHOOTING.md](docs/TROUBLESHOOTING.md)

---

**Quick access**: Bookmark this file for fast script reference! 📌
