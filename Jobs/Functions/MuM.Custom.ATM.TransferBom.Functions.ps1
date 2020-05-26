<#
	Customer: ATM
	
	Transfer a BOM to SAP Helperfunction for 

	(c) Mensch und Maschine Deutschland GmbH
#>

#Add-Type -Path "$($env:POWERJOBS_JOBSDIR)\Functions\ATM_PSP_SAP.dll"
Add-Type -Path "D:\Cloud\Mensch und Maschine - OPEN MIND\ATM - SAP Schnittstelle\VS\Stl\ATM_PSP_SAP_STL\ATM_PSP_SAP_STL\bin\Debug\ATM_PSP_SAP_STL.dll"

function CollectBomInfos([string] $itemnumber, [bool] $recursive) {

	function _CollectBomInfos([string] $in)
	{
		$bom=Get-VaultItemBOM -Number $in

		foreach ($line in $bom) {
			$row=[ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli]::new()
	
			# Old line from psp script
			# SET @bcpCommand = 'bcp "SELECT ''' + @Artikelnummer + ''',DRE_BEZ2, Cast(Round(X_QUANTITY,3,1)as decimal(14,3)),X_LONG_DESC FROM PSP_ATM.dbo.VIEW_XREF_CHILD_PART WHERE X_PARENT_AIMKEY=' + @aimkey +' ORDER BY X_POSITION" queryout' -- "%STL_TEMP%\stl.txt" -c -CACP -t; %SQL_LOGIN%'
	
			$row.Bez2H=$line.Bom_Number
			$row.Bez2K=$line._BEZ2
			$row.Menge=$line.Bom_Quantity # Maybe we need to round here
			$row.Altpos=$line._X_LONG_DESC
	
			$bomToSend.Add($row)
	
			if ($recursive) {
				TransferBom $line.Bom_Number
			}
		}
	}

	$bomToSend=New-Object Collections.Generic.List[ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli]

	_CollectBomInfos $itemnumber

	return $bomToSend.ToArray()
}

function UpdateBomToSap([ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli[]] $sapinfos) {
	
	$client = [ATM_PSP_SAP_STL.SAPSTLWS.Z_LO_ATM_CRE_CHNG_STUELIClient]::new()
	#User und PW
	$client.ClientCredentials.UserName.UserName = $connectionSap.User
	$client.ClientCredentials.UserName.Password = $connectionSap.Password
	$client.Open()

	return $client.ZLoAtmCreChngStueli($sapInfos)
}

function UpdateResultToVault($item, [ATM_PSP_SAP_STL.SAPSTLWS.ZLoAtmCreChngStueliResponse] $result) {
	
	#TODO Update to entityproperties
	
	#MuMVaultEntityAttribs 
	#$sapresult.Langtext
	#$sapresult.Ergebnis
	#$sapresult.Matnr
	#$sapresult.Partnr
	#$sapresult.Retaimkey
}