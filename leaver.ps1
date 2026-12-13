param(
    [Parameter(Mandatory = $true)]
    [string]$UserId,

    [Parameter(Mandatory = $true)]
    [string]$TenantId
)

Connect-MgGraph -TenantId $TenantId -Scopes "User.EnableDisableAccount.All","User.Read.All", "User.RevokeSessions.All" -NoWelcome

$memberships = Get-MgUserMemberOf -UserId $UserId -ErrorAction Stop

$memberships | ForEach-Object {
    [PSCustomObject]@{
        GroupOrRole = $_.AdditionalProperties["displayName"]
        Type        = $_.AdditionalProperties["@odata.type"] -replace "#Microsoft\.Graph\.", ""
        ID          = $_.Id
    }
}  | Export-Csv -Path "$PSScriptRoot\$UserId-Leaver-report-$(Get-Date -Format 'yyyy-MM-dd').csv"


Update-MgUser -UserId $UserId -AccountEnabled:$false -ErrorAction Stop
Revoke-MgUserSignInSession -UserId $UserId -Confirm:$false -ErrorAction Stop 



