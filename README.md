# Entra ID Identity Lifecycle Scripts

PowerShell scripts that automate the joiner, mover and leaver (JML) lifecycle in Microsoft Entra ID using the Microsoft Graph SDK, plus a read-only access report.

| Script | Purpose | Changes the tenant? |
|---|---|---|
| `access-report.ps1` | Reports a user's groups and roles | No |
| `joiners.ps1` | Creates new users from a CSV | Yes |
| `movers.ps1` | Moves a user to a new department's groups | Yes |
| `leaver.ps1` | Offboards a user | Yes |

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

## joiners.ps1

Creates one or more new users from a CSV. For each joiner it:

1. Generates a random temporary password
2. Creates the account, with the password set to change at first sign-in
3. Sets their manager
4. Adds them to their department's groups (from `groups.csv`), plus any groups for everyone

Each joiner is handled separately: if one fails, the rest still run. Every joiner gets a row in the audit log.

### Usage

```powershell
.\joiners.ps1 -CSV ".\joiners.csv" -TenantId "<tenant-id>"
```

### joiners.csv format

```csv
"DisplayName","UserPrincipalName","MailNickname","Dept","Manager"
Test Joiner One,testjoiner1@yourtenant.onmicrosoft.com,testjoiner1,IT,manager@yourtenant.onmicrosoft.com
```

`Dept` must match a department in `groups.csv`. `Manager` is the manager's UPN.

### Permissions (delegated)

- User.ReadWrite.All
- GroupMember.ReadWrite.All

### Output

| File | Contents |
|---|---|
| `joiners-log.csv` | Audit log: user, time, action, result, error, who ran it |

Passwords are never written to the log.

### Credit

The `New-RandomPassword` function is from [PowerShell Random Password Generator](https://powershellfaqs.com/powershell-random-password-generator/) by Bijay Kumar, PowerShell FAQs.

## movers.ps1

Moves a user to a new department. It compares the groups the user **has** with the groups their new department **needs**, then:

- Removes groups they no longer need
- Adds groups they are missing
- Keeps groups that are in both (for example All-Staff)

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

## leaver.ps1

Offboards a user in one run. Saves a report of their access first, then:

1. Disables the account
2. Revokes all sign-in sessions
3. Removes them from every group
4. Removes them from every directory role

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

## groups.csv

Maps departments to groups, and is used by the joiner and mover. Adding a department means editing this file, not the scripts.

```csv
"Groups","Dept","ObjectID"
All-Staff,Everyone,<group-object-id>
IT-Staff,IT,<group-object-id>
Finance-Staff,Finance,<group-object-id>
```

Rows with `Dept` set to `Everyone` apply to every department.

## Error handling

All scripts stop if the user can't be found or their memberships can't be read. The joiner, mover and leaver catch failures during their changes and record "Failed" and the error message in the audit log.

## Data in the repo

Reports and logs contain user data from the tenant, so CSV files are excluded by `.gitignore`. The exceptions are `groups.csv` (configuration) and `joiners.csv` (example test data).

## Notes

Built as a personal learning project in a home lab tenant, to practise PowerShell, Microsoft Graph and JML processes. All scripts were tested against throwaway test users, never an admin account.

## Planned improvements

- Joiner: a secure way to get the temporary password to the new starter (for example a Temporary Access Pass)
- Include nested (transitive) group memberships
- Retrieve all results for users with many memberships (paging)
- Add the time to report filenames
- Leaver: record which step failed in the audit log