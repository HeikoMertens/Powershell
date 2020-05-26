<#
	Customer: ATM
	
	Update Item from Vault to SAP

	(c) Mensch und Maschine Deutschland GmbH
#>

. "$($env:POWERJOBS_JOBSDIR)\Settings\MuM.Custom.ATM.SAP.Settings.ps1"

. "$($env:POWERJOBS_JOBSDIR)\Functions\MuM.Custom.ATM.UpdateItem.Functions.ps1"

Write-Host "Start Update Item from Vault to SAP: $($item.Name)"

$sapInfos=CollectItemInfos $item

$sapResult=UpdateToSap $sapInfos

UpdateResultToVault $sapResult

Write-Host "Update Item from Vault to SAP finished."
