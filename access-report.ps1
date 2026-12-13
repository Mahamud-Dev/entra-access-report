param(
    [Parameter(Mandatory = $true)]
    [string]$UserId,

    [Parameter(Mandatory = $true)]
    [string]$TenantId
)

Connect-MgGraph -TenantId $TenantId -Scopes "User.Read.All", "Directory.Read.All"

$user = Get-MgUser -UserId $UserId -ErrorAction Stop
$memberships = Get-MgUserMemberOf -UserId $UserId -ErrorAction Stop

$memberships | ForEach-Object {
    [PSCustomObject]@{
        UPN         = $user.UserPrincipalName
        GroupOrRole = $_.AdditionalProperties["displayName"]
        Type        = $_.AdditionalProperties["@odata.type"] -replace "#Microsoft\.Graph\.", ""
        ID          = $_.Id
        DisplayName = $user.DisplayName
        
    }
} | Export-Csv -Path "$PSScriptRoot\$UserId-access-report-$(Get-Date -Format 'yyyy-MM-dd').csv"