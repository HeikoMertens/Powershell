$vaultContext.ForceRefresh = $true
$fileId=$vaultContext.CurrentSelectionSet[0].Id
$dialog = $dsCommands.GetEditDialog($fileId)

#Vault oder #Vault.Custom laden?
$xamlFile = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault\Configuration\AssignReplacedBy.xaml"
$xamlFile_Custom = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault.Custom\Configuration\AssignReplacedBy.xaml"

if(Test-Path $xamlFile_Custom){
    $xamlFile = $xamlFile_Custom
}

$xamlFile = New-Object CreateObject.WPF.XamlFile "AssignReplacedBy", $xamlFile
$dialog.XamlFile = $xamlFile

$result = $dialog.Execute()

#$dsDiag.Trace($result)