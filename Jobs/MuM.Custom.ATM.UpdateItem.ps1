<#
	Customer: ATM
	
	Update Item from Vault to SAP

	(c) Mensch und Maschine Deutschland GmbH
#>

. "$($env:POWERJOBS_JOBSDIR)\Settings\MuM.Custom.ATM.SAP.Settings.ps1"
. "$($env:POWERJOBS_JOBSDIR)\Functions\Mum.Custom.ATM.Functions.ps1"

Write-Host "Start Update Item from Vault to SAP: $($item.Name)"

$sapInfos=CollectItemInfos $item

$sapResult=UpdateItemToSap $sapInfos

UpdateResultToVault $item $sapResult $entityAttribsItem

Write-Host "Update Item from Vault to SAP finished."
