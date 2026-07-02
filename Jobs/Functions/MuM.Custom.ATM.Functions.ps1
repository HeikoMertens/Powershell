<#
	Customer: ATM
	
	Transfer to SAP Helperfunction

	(c) Mensch und Maschine Deutschland GmbH
#>

Add-Type -Path "$($env:POWERJOBS_JOBSDIR)\Functions\ATM_PSP_SAP_STL.dll"
Add-Type -Path "$($env:POWERJOBS_JOBSDIR)\Functions\ATM_PSP_SAP.dll"

function CollectDrawingInfos([string] $itemnumber) {
	function FindDrawing($status) {
		return $drawingassocs | Where-Object { $_._State -eq $status } | Select-Object -First 1
	}

	$drawingassocs = Get-VaultItemAssociations -Number $item.Name -Tertiaries
	Write-Host "Collect Item Assocs ... $($drawingassocs.count) drawings found ..."

	$drawing = FindDrawing 'Freigegeben'

	if ($drawing.count -ne 1) {
		$drawing = FindDrawing 'In Prüfung'
		if ($drawing.count -ne 1) {
			$drawing = FindDrawing 'Geprüft'
		}
	}
	
	if ($drawing.count -eq 1) {
		Write-Host "Found corresponding drawing: State: $($drawing._State)', Fullpath: '$($drawing._FullPath)'"
	}
	else {
		Write-Host "No drawing found."
	}
	return $drawing
}

function CollectManufacturer($item) {

	Write-Host "Collect Manufacturer ..."
	for ($i = 1; $i -lt 6; $i++) {
		if ($item."VS-Schlüssel $i" -eq '1') {
			$ret = @{
				Hersteller      = $item."Hersteller $i";
				HerstellerTeile = $item."Herstellerteile-Nr $i"
			}
			Write-Host "Found Manufacturer $($i): $($ret | ConvertTo-Json -Compress)"
			return $ret
		}
	}
	Write-Host 'No Manufacturer with lvl 1 found.'
}

function CollectItemInfos($item) {

	Write-Host 'Collect Item infos ...'
	$sapItem = [ATM_PSP_SAP.SAPPARTWS.ZLoAtmCreChngMat]::new()

	#1SET @PassedVariable =  '"'+ @connectString + '"'+ ' ' +'"' + 
	#2@aimkey +'"' + ' ' + '"' +
	#3@Ident + '"' +' ' + '"' +
	#4@Artikelnummer + '"'+ ' ' + '"' +
	#5@version + '"'+ ' ' + + '"'+
	#6@revision + '"'+ ' ' + '"'+
	#7@versnr + '"'+ ' ' + '"'+
	#8@titel + '"'+ ' ' + '"'+
	#9@bezeichnung + '"'+ ' ' + '"'+
	#10@warengruppe + '"'+ ' ' + '"'+
	#11@mengeneinheit + '"'+ ' ' + '"'+
	#12@ce_konform + '"'+ ' ' + '"'+
	#13@militaergut + '"'+ ' ' + '"'+
	#14@gefahrstoff + '"'+ ' ' + '"'+
	#15@hersteller + '"'+ ' ' + '"'+
	#16@ordering+ '"' 

	$drawing = CollectDrawingInfos $item.Number
	$result = CollectManufacturer

	$aimkey = if ([string]::IsNullOrEmpty($item.AIMKEY)) { $vault.KnowledgeVaultService.GetPersistentIds("ITEM",$item.Id,"Latest") } else { $item.AIMKEY }

	$sapItem.Aimkey = $aimkey #Environment.GetCommandLineArgs(2)
	$sapItem.Bez1 = $item.'Beschreibung (Artikel, F)' #Environment.GetCommandLineArgs(9)
	$sapItem.Bez2 = $item.Artikelnummer #Environment.GetCommandLineArgs(4)
	$sapItem.Ce = $item.'CE-Kennzeichen' #Environment.GetCommandLineArgs(12)
	$sapItem.Gefahr = $item.Gefahrstoff #Environment.GetCommandLineArgs(14)
	$sapItem.Her1 = $result.Hersteller
	$sapItem.Mein = $item._Units#Environment.GetCommandLineArgs(11)
	$sapItem.Milgut = $item.Militärgut #Environment.GetCommandLineArgs(13)
	$sapItem.Ord1 = $result.HerstellerTeile#Environment.GetCommandLineArgs(16)
	$sapItem.Revision = $drawing._Revision #Environment.GetCommandLineArgs(6)
	$sapItem.Titel = $item.'Titel (Artikel, F)'#Environment.GetCommandLineArgs(8)
	$sapItem.Tkz = $item.Name #Environment.GetCommandLineArgs(3)
	$sapItem.Version = $drawing.Version#Environment.GetCommandLineArgs(5)
	$sapItem.Versorgungsnr = $item.'Versorgungsnr.' #Environment.GetCommandLineArgs(7)
	$sapItem.Wareng = if ($null -eq $item.Warengruppe) { "" } else { -join $item.Warengruppe[0..3] } #Environment.GetCommandLineArgs(10)

	Write-Host 'Collect item infos finished.'
	return $sapItem
}

function UpdateItemToSap($sapinfos) {
	
	Write-Host 'Update item to sap ...'
	if ($global:MuMSapConnectionTestmode -ne $true) {
		Write-Host 'Connect to sap ...'
		$basicBinding=[System.ServiceModel.BasicHttpBinding]::new("BasicHttpSecurityMode.TransportCredentialOnly")
		$endpoint=[System.ServiceModel.EndpointAddress]::new($serviceEndpoints.Item)
		$basicBinding.Security.Transport.ClientCredentialType = HttpClientCredentialType.Basic
		$client = [ATM_PSP_SAP.SAPPARTWS.Z_LO_ATM_CRE_CHNG_MATClient]::new($basicBinding, $endpoint)
		#User und PW
		$client.ClientCredentials.UserName.UserName = $connectionSap.User
		$client.ClientCredentials.UserName.Password = $connectionSap.Password
		Write-Host 'Open connection ...'
		$client.Open()
		Write-Host 'Update item to sap done.'

		return $client.ZLoAtmCreChngMat($sapInfos)
	}
	else {
		Write-Host 'Update item ---=== TESTMODE ONLY ===--- no update to sap.'
		return @{ Langtext = "---TEST ONLY--- Update Item"; Ergebnis = "Ok"; Matnr = "4711"; Partnr = "12345X"; Retaimkey = "123.456" }
	}
}

function CollectBomInfos([string] $itemnumber, [bool] $recursive) {

	function _CollectBomInfos([string] $in) {
		$bom = Get-VaultItemBOM -Number $in

		foreach ($line in $bom) {
			$row = [ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli]::new()
	
			# Old line from psp script
			# SET @bcpCommand = 'bcp "SELECT ''' + @Artikelnummer + ''',DRE_BEZ2, Cast(Round(X_QUANTITY,3,1)as decimal(14,3)),X_LONG_DESC FROM PSP_ATM.dbo.VIEW_XREF_CHILD_PART WHERE X_PARENT_AIMKEY=' + @aimkey +' ORDER BY X_POSITION" queryout' -- "%STL_TEMP%\stl.txt" -c -CACP -t; %SQL_LOGIN%'
	
			$row.Bez2H = $line.Bom_Name
			$row.Bez2K = $line.Artikelnummer
			$row.Menge = $line.Bom_Quantity # Maybe we need to round here
			$row.Altpos = $line.'_Description(Item,CO)'
	
			$bomToSend.Add($row)

			if ($recursive) {
				_CollectBomInfos $line.Bom_Name
			}
		}
	}

	Write-Host 'Collect BOM ...'
	$bomToSend = New-Object Collections.Generic.List[ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli]

	_CollectBomInfos $itemnumber
	Write-Host 'Collect BOM finished.'
	return $bomToSend.ToArray()
}

function UpdateBomToSap([ATM_PSP_SAP_STL.SAPSTLWS.ZloSAtmStueli[]] $sapinfos) {
	
	if ($global:MuMSapConnectionTestmode -ne $true) {
		Write-Host 'Connect to sap ...'
		$basicBinding=[System.ServiceModel.BasicHttpBinding]::new()
		$endpoint=[System.ServiceModel.EndpointAddress]::new($serviceEndpoints.Bom)
		$client = [ATM_PSP_SAP_STL.SAPSTLWS.Z_LO_ATM_CRE_CHNG_STUELIClient]::new($basicBinding, $endpoint)
		$client.ClientCredentials.UserName.UserName = $connectionSap.User
		$client.ClientCredentials.UserName.Password = $connectionSap.Password
		Write-Host 'Open connection ...'
		$client.Open()
		Write-Host 'Update bom to sap done.'

		return $client.ZLoAtmCreChngStueli($sapInfos)
	}
	else {
		return @{ Langtext = "---TEST ONLY--- Update Bom"; Ergebnis = "Ok"; Matnr = "4711"; Partnr = "12345X"; Retaimkey = "123.456" }
	}
}

function Set-MuMVaultEntityAttribs {
	[outputtype([void])]
	Param (
		[Parameter(Mandatory)]
		[long] $entityId,
		[Parameter(Mandatory)]
		[string] $namespace,
		[Parameter(Mandatory)]
		[hashtable] $fields
	)

	foreach ($v in $fields.GetEnumerator()) {
		$vault.PropertyService.SetEntityAttribute($entityId, $namespace, $v.Name, $v.Value)
	}
}

function UpdateResultToVault($item, $namespace, $result) {
	
	$date = (Get-Date).ToString("g")
	$fields = @{
		LastUpdate = $date
		Langtext   = $result.Langtext
		Ergebnis   = $result.Ergebnis
		Matnr      = $result.Matnr
		Partnr     = $result.Partnr
		Retaimkey  = $result.Retaimkey
	}

	Set-MuMVaultEntityAttribs -entityId $item.MasterId -namespace $namespace -fields $fields
}

function UpdateItemNumberInVault($item, $result) {
	if ($item.Artikelnummer -ne $result.Partnr) {
		Write-Host "Update Artikelnummer in Vault is needed."

		$props = @{
			Artikelnummer = $result.Partnr
		}
		# We set this value to disable the update of the vault event on update of item
		[System.Environment]::SetEnvironmentVariable("MUM_UPDATE_BY_JOBPROCESSOR", "TRUE")
		Update-VaultItem -Number $item.Name -Properties $props

	}
}
