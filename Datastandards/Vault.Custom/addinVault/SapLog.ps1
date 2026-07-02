
function Get-MuMVaultEntityAttribs {
	[OutputType([pscustomobject])]
	Param (
		[Parameter(Mandatory)]
		[long] $entityId,
		[Parameter(Mandatory)]
		[string] $namespace
	)

	$data = $vault.PropertyService.GetEntityAttributes($entityId, $namespace)
	$hash = @{ }
	foreach ($d in $data) {
		$hash[$d.Attr] = $d.Val
	}
	return [pscustomobject]$hash
}

function GetLogInfos($item) {

    $text=""

    $itemlog=Get-MuMVaultEntityAttribs -entityId $item.MasterId -namespace 'MuM.Custom.ATM.Item'
    if ($null -eq $itemlog.Ergebnis) {
        $text+="Bisher keine Artikelübergabe mit Vault an SAP für diesen Artikel.`n`n"
    } else {
		$text+="Letztes Update: $($itemlog.LastUpdate)`n"
        $text+="Ergebnis: $($itemlog.Ergebnis)`n"
        $text+="Matnr: $($itemlog.Matnr)`n"
        $text+="Partnr: $($itemlog.Partnr)`n"
        $text+="Retaimkey: $($itemlog.Retaimkey)`n`n"
    }

    $bomlog=Get-MuMVaultEntityAttribs -entityId $item.MasterId -namespace 'MuM.Custom.ATM.Bom'
    if ($null -eq $bomlog.Ergebnis) {
        $text+="Bisher keine Stücklistenübergabe mit Vault an SAP für diesen Artikel.`n`n"
    } else {
		$text+="Letztes Update: $($bomlog.LastUpdate)`n"
        $text+="Ergebnis: $($bomlog.Ergebnis)`n"
        $text+="Matnr: $($bomlog.Matnr)`n"
        $text+="Partnr: $($bomlog.Partnr)`n"
        $text+="Retaimkey: $($bomlog.Retaimkey)`n"
    }

    return $text

}

