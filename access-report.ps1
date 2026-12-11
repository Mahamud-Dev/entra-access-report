param(
       [Parameter(Mandatory=$true)]
        [string]$UserId,
         
        [Parameter(Mandatory=$true)]
        [string]$TenantId
)

Connect-MgGraph -TenantId $TenantId
$user = Get-MgUser -UserId $UserId -ErrorAction Stop
$memberships = Get-MgUserMemberOf -UserId $UserId
$memberships | ForEach-Object {
    [PSCustomObject]@{
	UPN = $user.UserPrincipalName
 	GroupOrRole = $_.AdditionalProperties["displayName"]
	DisplayName = $user.DisplayName
    }
} | Export-Csv -Path "$PSScriptRoot\$userID-access-report-$(Get-Date -Format 'yyyy-MM-dd').csv"


