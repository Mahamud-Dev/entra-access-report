param(
    [Parameter(Mandatory = $true)]
    [string]$UserId,

    [Parameter(Mandatory = $true)]
    [string]$TenantId
)

# 1. Connect
Connect-MgGraph -TenantId $TenantId -Scopes "User.RevokeSessions.All","User.EnableDisableAccount.All", "User.Read.All", "Directory.Read.All" , "GroupMember.ReadWrite.All", "RoleManagement.ReadWrite.Directory" -NoWelcome
$me = Invoke-MgGraphRequest -Method GET https://graph.microsoft.com/v1.0/me
$performedBy = $me["userPrincipalName"]
# 2. Looking up the user
$user = Get-MgUser -UserId $UserId -ErrorAction Stop
# 3. Looking up the user and their memberships
$memberships = Get-MgUserMemberOf -UserId $UserId -ErrorAction Stop
# 4. Save the report: ONLY records, changes nothing
$memberships | ForEach-Object {
    [PSCustomObject]@{
        UPN         = $user.UserPrincipalName
        GroupOrRole = $_.AdditionalProperties["displayName"]
        Type        = $_.AdditionalProperties["@odata.type"] -replace "#Microsoft\.Graph\.", ""
        ID          = $_.Id
        DisplayName = $user.DisplayName
    }
} | Export-Csv -Path "$PSScriptRoot\$UserId-Leaver-report-$(Get-Date -Format 'yyyy-MM-dd').csv"

$result = "Success"
$errorMessage = $null
try {
    # 5. Disable and revoke
    try {
        Update-MgUser -UserId $UserId -AccountEnabled:$false -ErrorAction Stop
    }
    catch {
        Write-Warning "Failed: $($_.Exception.Message)"
        throw $_   # re-raises the original error
    }
    Revoke-MgUserSignInSession -UserId $user.userPrincipalName -ErrorAction Stop -Confirm:$false
    # 6. Remove from groups
    foreach ($membership in $memberships) {
        if ($membership.AdditionalProperties["@odata.type"] -eq "#Microsoft.Graph.Group"){
            Remove-MgGroupMemberDirectoryObjectByRef  -GroupId $membership.Id -DirectoryObjectId $User.Id -ErrorAction Stop -Confirm:$false
        }
    }
    # 7. Remove directory roles
    foreach ($membership in $memberships) {
        if ($membership.AdditionalProperties["@odata.type"] -eq "#Microsoft.Graph.DirectoryRole"){
            Remove-MgDirectoryRoleMemberDirectoryObjectByRef  -DirectoryRoleId $membership.Id -DirectoryObjectId $User.Id -ErrorAction Stop -Confirm:$false
        }
    }
}
catch {
    $result = "Failed"
    $errorMessage = $_.Exception.Message
}

# 8. Write a leaver log (always runs, success or failure)
[PSCustomObject]@{
        User = $user.ID
        Time = Get-Date
        Action = "Disabled and removed from groups and roles"
        Result = $result
        Error = $errorMessage
        Individual = $performedBy
    }
| Export-Csv -Path "$PSScriptRoot\$UserId-Disable-report.csv" -Append

if ($result -eq "Failed") { throw $errorMessage }