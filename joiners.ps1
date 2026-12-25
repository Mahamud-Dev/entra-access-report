# 1. Params 
param(

    [Parameter(Mandatory = $true)]
    [string]$CSV,

    [Parameter(Mandatory = $true)]
    [string]$TenantId

)

# New-RandomPassword from "PowerShell Random Password Generator" by Bijay Kumar, PowerShell FAQs
# https://powershellfaqs.com/powershell-random-password-generator/

function New-RandomPassword {
    param([ValidateRange(8, 128)][int]$Length = 16)

    $sets = 'ABCDEFGHJKLMNPQRSTUVWXYZ', 'abcdefghijkmnopqrstuvwxyz', '23456789', '!@#$%^&*-_=+?'
    $rng  = [System.Security.Cryptography.RandomNumberGenerator]::Create()

    function Get-Index([int]$Count) {
        $byte  = [byte[]]::new(1)
        $limit = 256 - (256 % $Count)
        do { $rng.GetBytes($byte) } while ($byte[0] -ge $limit)
        $byte[0] % $Count
    }

    $all   = -join $sets
    $chars = foreach ($set in $sets) { $set[(Get-Index $set.Length)] }
    $chars += foreach ($n in 1..($Length - $sets.Count)) { $all[(Get-Index $all.Length)] }

    for ($i = $chars.Count - 1; $i -gt 0; $i--) {
        $j = Get-Index ($i + 1)
        $chars[$i], $chars[$j] = $chars[$j], $chars[$i]
    }
    -join $chars
}

# 2. Connect
Connect-MgGraph -TenantId $TenantId -Scopes "User.ReadWrite.All", "GroupMember.ReadWrite.All"
$me = Invoke-MgGraphRequest -Method GET https://graph.microsoft.com/v1.0/me
$performedBy = $me["userPrincipalName"]

# 3. Read the joiners CSV
Write-Output "Reading CSV: $CSV"
$joiners = Import-Csv -Path $CSV
$Groups = Import-Csv -Path "$PSScriptRoot\groups.csv"
Write-Output $joiners
Write-Output $Groups



# 4. For each joiner in the CSV:
foreach ($person in $joiners) {
    $result = "Success"
    $errorMessage = $null

    
$needs = $Groups | Where-Object {$_.Dept -eq $person.dept  -or $_.Dept -eq 'everyone'} |
ForEach-Object { $_.ObjectID }
Write-Output $needs


    try {

        # 4a. Generate a temp password
        $tempPassword = New-RandomPassword -Length 20

        # 4b. Create the account
        $NewAccount = New-MgUser -DisplayName $person.DisplayName -UserPrincipalName $person.UserPrincipalName -MailNickname $person.MailNickname -PasswordProfile @{Password = $tempPassword; ForceChangePasswordNextSignIn = $true} -AccountEnabled -ErrorAction Stop

        # 4c. Set the manager
        $Manager = @{
            "@odata.id" = "https://graph.microsoft.com/v1.0/users/$($person.Manager)"
        }
        Set-MgUserManagerByRef -UserId $person.UserPrincipalName -BodyParameter $Manager -ErrorAction Stop

        # 4d. Add to their department's groups

        foreach ($things in $needs){
         New-MgGroupMember -GroupId $things -DirectoryObjectId $NewAccount.Id -ErrorAction Stop -Confirm:$false
    }

    }
    catch {
        $result = "Failed"
        $errorMessage = $_.Exception.Message
        Write-Error -Message $errorMessage
    }

    # 4e. Write a log row for this joiner
    $logRow = [PSCustomObject]@{
        User       = $person.UserPrincipalName
        Time       = Get-Date
        Action     = "Create Account"
        Result     = $result
        Error      = $errorMessage
        Individual = $performedBy
    }

    $logRow | Export-Csv -Path "$PSScriptRoot\joiners-log.csv" -Append
}