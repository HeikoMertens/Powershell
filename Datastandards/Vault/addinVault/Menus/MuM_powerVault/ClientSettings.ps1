$dialog = $dsCommands.GetCreateFolderDialog(1)

#Vault oder #Vault.Custom laden?
$xamlFile = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault\Configuration\ClientSettings.xaml"
$xamlFile_Custom = $env:ProgramData + "\Autodesk\Vault 2019\Extensions\DataStandard\Vault.Custom\Configuration\ClientSettings.xaml"

if(Test-Path $xamlFile_Custom){
    $xamlFile = $xamlFile_Custom
}

$xamlFile = New-Object CreateObject.WPF.XamlFile "ClientSettings", $xamlFile
$dialog.XamlFile = $xamlFile

$result = $dialog.Execute()