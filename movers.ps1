param(
    [Parameter(Mandatory = $true)]
    [string]$NewDept,

    [Parameter(Mandatory = $true)]
    [string]$UserId,

    [Parameter(Mandatory = $true)]
    [string]$TenantId
)


# 1. Connecting, looking up the user, saving a report first
Connect-MgGraph -TenantId $TenantId -Scopes "User.Read.All", "Directory.Read.All" , "GroupMember.ReadWrite.All" -NoWelcome
$me = Invoke-MgGraphRequest -Method GET https://graph.microsoft.com/v1.0/me
$performedBy = $me["userPrincipalName"]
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
} | Export-Csv -Path "$PSScriptRoot\$UserId-mover-report-$(Get-Date -Format 'yyyy-MM-dd').csv"

# 2. Reading your CSV

$csv = Import-Csv -Path "$PSScriptRoot\groups.csv"


# 3. Getting Has
$has = foreach ($membership in $memberships) {
if ($membership.AdditionalProperties["@odata.type"] -eq "#Microsoft.Graph.Group"){
$membership.ID
}
}
write-output $has

# 4. Getting Needs
$needs = $CSV | Where-Object {$_.Dept -eq $NewDept  -or $_.Dept -eq 'everyone'} |
ForEach-Object { $_.ObjectID }
Write-Output $needs

# 5. Comparing them
$lose = $has | Where-Object { $_ -notin $needs  }
Write-Output $lose 
$gain =  $needs | Where-Object { $_ -notin $has  }
Write-Output $gain
$keep =  $needs | Where-Object { $has -contains $_  }
Write-Output $keep

$result = "Success"

try {

    # 6. Removing    
    foreach ( $items in $lose){
        Remove-MgGroupMemberDirectoryObjectByRef  -GroupId $items -DirectoryObjectId $User.Id -ErrorAction Stop -Confirm:$false
    }
    # 7. Adding
    foreach ($things in $gain){
        New-MgGroupMember -GroupId $things -DirectoryObjectId $User.Id -ErrorAction Stop -Confirm:$false
    }
}
catch {
    $result = "Failed"
    $errorMessage = $_.Exception.Message
}

# 8. Write the mover log (always runs)
[PSCustomObject]@{
        User = $user.ID
        Time = Get-Date
        Action = "Moving user to new group"
        Result = $result
        Error = $errorMessage
        Individual = $performedBy
    }
 | Export-Csv -Path "$PSScriptRoot\$UserId-Mover.csv" -Append

if ($result -eq "Failed") { throw $errorMessage }