<#
	Customer: ATM
	
	Update Item from Vault to SAP

	(c) Mensch und Maschine Deutschland GmbH
#>

. "$($env:POWERJOBS_JOBSDIR)\Settings\MuM.Custom.ATM.SAP.Settings.ps1"
. "$($env:POWERJOBS_JOBSDIR)\Functions\Mum.Custom.ATM.Functions.ps1"

Write-Host "Start Update Item from Vault to SAP: $($item.Name)"

# Update to the latest item
$global:item = Get-VaultItem -Number $item.Name

$sapInfos = CollectItemInfos $item

$sapResult = UpdateItemToSap $sapInfos

UpdateItemNumberInVault $item $sapResult

UpdateResultToVault -item $item -namespace $entityAttribsItem -result $sapResult

Write-Host "Update Item from Vault to SAP finished."
