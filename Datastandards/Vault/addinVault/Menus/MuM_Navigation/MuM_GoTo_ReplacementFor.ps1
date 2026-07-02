#Default Einstellungen aus der Custom.ps1 laden
MuM_SetDefaultSettings

#Zu welcher Eigenschaft soll navigiert werden?
$DispName = $global:MuM_ReplacementForPropName

#Hauptlogik einbinden
."$env:ProgramData\Autodesk\Vault 2019\Extensions\DataStandard\Vault\addinVault\Menus\MuM_Navigation\MuM_GoTo_Core.ps1"
