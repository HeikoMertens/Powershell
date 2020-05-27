<#
	Customer: ATM
	
	Transfer a BOM to SAP

	(c) Mensch und Maschine Deutschland GmbH
#>

. "$($env:POWERJOBS_JOBSDIR)\Settings\MuM.Custom.ATM.SAP.Settings.ps1"
. "$($env:POWERJOBS_JOBSDIR)\Functions\Mum.Custom.ATM.Functions.ps1"

$recursive=$job.BomRecursive -as [boolean]

if ($null -ne $recursive) {
	$recursive=$true
}

$bomInfos=CollectBomInfos $item.Number $recursive

$sapResult=UpdateBomToSap $bomInfos

UpdateResultToVault $item $sapResult $entityAttribsBom

Write-Host "Update Item from Vault to SAP finished."
