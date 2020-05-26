<#
	Customer: ATM
	
	Transfer a Item to SAP Helperfunction

	(c) Mensch und Maschine Deutschland GmbH
#>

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

	Write-Host "Found corresponding drawing: '$($drawing._FullPath)'"
	return $drawing
}

function CollectHersteller($item) {

	Write-Host "Collect 'Hersteller' ..."
	for ($i = 1; $i -lt 6; $i++) {
		if ($item."VS-Schlüssel $i" -eq '1') {
			$ret = @{
				Hersteller      = $item."Hersteller $i";
				HerstellerTeile = $item."Herstellerteile-Nr $i"
			}
			Write-Host "Found $i"
			return $ret
		}
	}
}

function CollectItemInfos($item) {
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

	$drawing=CollectDrawingInfos $item.Number
	$result = CollectHersteller

	$sapItem.Aimkey = $item.AIMKEY #Environment.GetCommandLineArgs(2)
	$sapItem.Bez1 = $item.'Beschreibung (Artikel, F)' #Environment.GetCommandLineArgs(9)
	$sapItem.Bez2 = $item.Number #Environment.GetCommandLineArgs(4)
	$sapItem.Ce = $item.'CE-Kennzeichen' #Environment.GetCommandLineArgs(12)
	$sapItem.Gefahr = $item.Gefahrstoff #Environment.GetCommandLineArgs(14)
	$sapItem.Her1 = $result.Hersteller
	$sapItem.Mein = $item._Units#Environment.GetCommandLineArgs(11)
	$sapItem.Milgut = $item.Militärgut #Environment.GetCommandLineArgs(13)
	$sapItem.Ord1 = $result.HerstellerTeile#Environment.GetCommandLineArgs(16)
	$sapItem.Revision = $drawing._Revision #Environment.GetCommandLineArgs(6)
	$sapItem.Titel = $item.'Titel (Artikel, F)'#Environment.GetCommandLineArgs(8)
	$sapItem.Tkz = $item.IDENT #Environment.GetCommandLineArgs(3)
	$sapItem.Version = $drawing.Version#Environment.GetCommandLineArgs(5)
	$sapItem.Versorgungsnr = $item.'Versorgungsnr.' #Environment.GetCommandLineArgs(7)
	$sapItem.Wareng = if ($null -eq $item.Warengruppe) { "" } else { -join $item.Warengruppe[0..3] } #Environment.GetCommandLineArgs(10)

	return $sapItem
}

function UpdateToSap($sapinfos) {
	
	$client = [ATM_PSP_SAP.SAPPARTWS.Z_LO_ATM_CRE_CHNG_MATClient]::new()
	#User und PW
	$client.ClientCredentials.UserName.UserName = $connectionSap.User
	$client.ClientCredentials.UserName.Password = $connectionSap.Password
	$client.Open()

	return $client.ZLoAtmCreChngMat($sapInfos)
}

function UpdateResultToVault($item, [ATM_PSP_SAP.SAPPARTWS.ZLoAtmCreChngMatResponse]$sapresult) {

	#TODO Update to entityproperties
	
	# MuMVaultEntityAttribs 
	#$sapresult.Langtext
	#$sapresult.Ergebnis
	#$sapresult.Matnr
	#$sapresult.Partnr
	#$sapresult.Retaimkey
}