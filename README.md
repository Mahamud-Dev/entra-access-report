# Entra ID Access Report

A PowerShell script that reports a user's group and role memberships in Microsoft Entra ID and saves them to a dated CSV file.

## What it does

Given a user's UPN and a tenant, the script connects to Microsoft Graph, looks up the user and lists every group and directory role they belong to. Each membership becomes one row in the report, labelled with its type and object ID.

## Requirements

- PowerShell 7
- The Microsoft.Graph PowerShell module (`Install-Module Microsoft.Graph -Scope CurrentUser`)
- An Entra ID tenant, and an account able to read users and their memberships (for example `User.Read.All` and `Directory.Read.All`)

No paid Entra ID licence is needed.

## Usage

    .\access-report.ps1 -UserId "user@yourtenant.onmicrosoft.com" -TenantId "yourtenant.onmicrosoft.com"

Both parameters are required. If either is left out, PowerShell prompts for it before the script runs.

## Output

A file named `<UPN>-access-report-YYYY-MM-DD.csv`, saved in the same folder as the script. Each user gets their own file, so running the report for several users on the same day doesn't overwrite earlier reports.

| Column | Description |
|---|---|
| UPN | The user's sign-in name |
| GroupOrRole | Display name of the group or role |
| Type | `group` or `directoryRole` |
| ID | Object ID of the group or role, which stays the same even if it's renamed |
| DisplayName | The user's display name |

Reports contain user data from the tenant, so CSV files are excluded from the repo by `.gitignore`.

## Error handling

If the user can't be found, or their memberships can't be read, the script stops at that point instead of continuing and writing an incomplete or misleading report.

## Notes

Built as a personal learning project in a home lab tenant, to practise PowerShell and the Microsoft Graph SDK. It is read-only and makes no changes to the tenant.

## Planned improvements

- Request Graph permission scopes explicitly
- Include nested (transitive) group memberships
- Retrieve all results for users with many memberships (paging)
- Add the time to the filename, so the same user can be reported on more than once a day