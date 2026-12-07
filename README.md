\# Entra ID Access Report



A PowerShell script that reports a user's group and role memberships in Microsoft Entra ID and saves them to a dated CSV file.



\## What it does



Given a user's UPN, the script connects to Microsoft Graph, looks up the user and lists every group and directory role they belong to. Each membership becomes one row in the report.



\## Requirements



\- PowerShell 7

\- The Microsoft.Graph PowerShell module (`Install-Module Microsoft.Graph -Scope CurrentUser`)

\- An Entra ID tenant, and an account permitted to consent to the `User.Read.All` and `Directory.Read.All` Graph permissions



\## Usage



Replace `yourtenant.onmicrosoft.com` in the script with your own tenant, then run:



&#x20;   .\\access-report.ps1 -UserId "user@yourtenant.onmicrosoft.com"



\## Output



A file named `access-report-YYYY-MM-DD.csv` in the folder you ran the script from, with these columns:



| UPN | GroupOrRole | DisplayName |

|---|---|---|



\## Notes



Built as a personal learning project in a home lab tenant, to practise PowerShell and the Microsoft Graph SDK. It is read-only and makes no changes to the tenant.

