param(
    [string]$UserId
)

Connect-MgGraph -TenantId "yourtenant.onmicrosoft.com"
$user = Get-MgUser -UserId $UserId
$memberships = Get-MgUserMemberOf -UserId $UserId
$memberships | ForEach-Object {
    [PSCustomObject]@{
        UPN         = $user.UserPrincipalName
        GroupOrRole = $_.AdditionalProperties["displayName"]
        DisplayName = $user.DisplayName
    }
} | Export-Csv -Path ".\access-report-$(Get-Date -Format 'yyyy-MM-dd').csv"