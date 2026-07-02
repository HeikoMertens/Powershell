<#
	Customer: ATM
	
	Transfer a BOM to SAP

	(c) Mensch und Maschine Deutschland GmbH
#>

. "$($env:POWERJOBS_JOBSDIR)\Settings\MuM.Custom.ATM.SAP.Settings.ps1"
. "$($env:POWERJOBS_JOBSDIR)\Functions\Mum.Custom.ATM.Functions.ps1"

Write-Host "Start Update Bom from Vault to SAP: $($item.Name)"

$global:item = Get-VaultItem -Number $item.Name

$recursive = $job.BomRecursive -as [boolean]

if ($null -ne $recursive) {
	$recursive = $false
}

$bomInfos = CollectBomInfos $item.Name $recursive

$sapResult = UpdateBomToSap $bomInfos

UpdateResultToVault -item $item -result $sapResult -namespace $entityAttribsBom

Write-Host "Update Item from Vault to SAP finished."
