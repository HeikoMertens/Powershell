$dialog = $dsCommands.GetCreateFolderDialog(1)

#Vault oder #Vault.Custom laden?
$xamlFile = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault\Configuration\ReserveNumbers.xaml"
$xamlFile_Custom = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault.Custom\Configuration\ReserveNumbers.xaml"

if(Test-Path $xamlFile_Custom){
    $xamlFile = $xamlFile_Custom
}

$xamlFile = New-Object CreateObject.WPF.XamlFile "ReserveNumbers", $xamlFile
$dialog.XamlFile = $xamlFile

$dialog.Execute()