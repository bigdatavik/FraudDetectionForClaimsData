# Recovery System

This folder contains tools and documentation for recovering from Databricks app deletion or state mismatch issues.

## 🚨 Quick Recovery

If your app was deleted or you're seeing state mismatch errors:

```bash
./recover_deleted_app.sh dev
```

**Time**: 3-5 minutes (fully automated)

## 📁 Files

### Scripts

- **`recover_deleted_app.sh`** - Automated recovery script
  - Cleans bundle state (local + remote)
  - Resets Terraform state
  - Creates app fresh with new service principal
  - Grants permissions
  - Deploys source code
  - Verifies deployment

- **`check_status.sh`** - System health checker
  - Checks app status
  - Verifies catalog and tables
  - Validates UC functions
  - Shows app URL

### Documentation

- **`RECOVERY.md`** - Complete recovery guide
  - When to use recovery
  - Step-by-step instructions
  - Manual recovery procedures
  - Troubleshooting

- **`RECOVERY_SYSTEM_SUMMARY.txt`** - Technical summary
  - System architecture
  - Recovery process details
  - Implementation notes

## 🔍 When to Use

Use the recovery system when you see:
- `App with name frauddetection-dev does not exist or is deleted`
- `State mismatch` errors
- App shows as deleted in Databricks UI
- Bundle deploy fails due to missing app

## ✅ What Gets Preserved

Recovery does **NOT** delete:
- ✅ Unity Catalog
- ✅ All tables
- ✅ UC Functions
- ✅ Vector Search index
- ✅ Your data

Only recreates:
- App infrastructure
- Service principal (new ID)
- App permissions

## 📖 Usage Examples

### Check System Health
```bash
./check_status.sh dev
```

### Recover Dev Environment
```bash
./recover_deleted_app.sh dev
```

### Recover Staging
```bash
./recover_deleted_app.sh staging
```

### Recover Production
```bash
./recover_deleted_app.sh prod
```

## 🔗 Related Documentation

- [Main README](../README.md) - Project overview
- [SCRIPTS.md](../SCRIPTS.md) - All scripts reference
- [docs/TROUBLESHOOTING.md](../docs/TROUBLESHOOTING.md) - Common issues
