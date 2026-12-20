# Entra ID Identity Lifecycle Scripts

PowerShell scripts that automate identity tasks in Microsoft Entra ID using the Microsoft Graph SDK: reporting a user's access, offboarding a leaver, and moving a user between departments.

| Script | Purpose | Changes the tenant? |
|---|---|---|
| `access-report.ps1` | Reports a user's groups and roles | No |
| `leaver.ps1` | Offboards a user | Yes |
| `movers.ps1` | Moves a user to a new department's groups | Yes |

## Requirements

- PowerShell 7
- The Microsoft.Graph PowerShell module (`Install-Module Microsoft.Graph -Scope CurrentUser`)
- An Entra ID tenant, and an account with the permissions listed for each script

No paid Entra ID licence is needed.

## access-report.ps1

Given a user's UPN and a tenant, the script connects to Microsoft Graph, looks up the user and lists every group and directory role they belong to. Each membership becomes one row in the report.

### Usage

```powershell
.\access-report.ps1 -UserId "user@yourtenant.onmicrosoft.com" -TenantId "<tenant-id>"
```

Both parameters are required. If either is left out, PowerShell prompts for it.

### Permissions (delegated)

- User.Read.All
- Directory.Read.All

### Output

A file named `<UPN>-access-report-YYYY-MM-DD.csv`, saved in the script's folder.

| Column | Description |
|---|---|
| UPN | The user's sign-in name |
| GroupOrRole | Display name of the group or role |
| Type | `group` or `directoryRole` |
| ID | Object ID of the group or role, which stays the same even if it's renamed |
| DisplayName | The user's display name |

## leaver.ps1

Offboards a user in one run. Saves a report of their access first, then:

1. Disables the account
2. Revokes all sign-in sessions
3. Removes them from every group
4. Removes them from every directory role

Every run writes a row to an audit log, whether it succeeds or fails.

### Usage

```powershell
.\leaver.ps1 -UserId "user@yourtenant.onmicrosoft.com" -TenantId "<tenant-id>"
```

### Permissions (delegated)

- User.Read.All
- Directory.Read.All
- User.EnableDisableAccount.All
- User.RevokeSessions.All
- GroupMember.ReadWrite.All
- RoleManagement.ReadWrite.Directory

### Output

| File | Contents |
|---|---|
| `<UserId>-Leaver-report-<date>.csv` | The user's groups and roles before any changes |
| `<UserId>-Disable-report.csv` | Audit log: user, time, action, result, error, who ran it |

## movers.ps1

Moves a user to a new department. It compares the groups the user **has** with the groups their new department **needs**, then:

- Removes groups they no longer need
- Adds groups they are missing
- Keeps groups that are in both (for example All-Staff)

The department-to-group mapping lives in `groups.csv`, so adding a department means editing the CSV, not the script.

### groups.csv format

```csv
"Groups","Dept","ObjectID"
All-Staff,Everyone,<group-object-id>
IT-Staff,IT,<group-object-id>
Finance-Staff,Finance,<group-object-id>
```

Rows with `Dept` set to `Everyone` apply to every department.

### Usage

```powershell
.\movers.ps1 -UserId "user@yourtenant.onmicrosoft.com" -NewDept "Finance" -TenantId "<tenant-id>"
```

### Permissions (delegated)

- User.Read.All
- Directory.Read.All
- GroupMember.ReadWrite.All

### Output

| File | Contents |
|---|---|
| `<UserId>-mover-report-<date>.csv` | The user's groups and roles before the move |
| `<UserId>-Mover.csv` | Audit log: user, time, action, result, error, who ran it |

## Error handling

All scripts stop if the user can't be found or their memberships can't be read, so they never write an incomplete or misleading report. The leaver and mover catch failures during their changes, record "Failed" and the error message in the audit log, and then stop.

## Data in the repo

Reports and logs contain user data from the tenant, so CSV files are excluded by `.gitignore`. The one exception is `groups.csv`, which is the mover's configuration and holds only group names and IDs.

## Notes

Built as a personal learning project in a home lab tenant, to practise PowerShell, Microsoft Graph and joiner/mover/leaver (JML) processes. All scripts were tested against a throwaway test user, never an admin account.

## Planned improvements

- Joiner script
- Include nested (transitive) group memberships
- Retrieve all results for users with many memberships (paging)
- Add the time to report filenames, so the same user can be reported on more than once a day
- Leaver: record which step failed in the audit log