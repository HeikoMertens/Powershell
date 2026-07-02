#Sucht eine Datei anhand des exakten Dateinamens und gibt das Suchergebnis zurück
function MuM_SearchFileByExactName {
    param(
        [Parameter(Mandatory=$true)]
        $SearchName)
    
    $srchConds = New-Object autodesk.Connectivity.WebServices.SrchCond[] 1
    $srchCond = New-Object autodesk.Connectivity.WebServices.SrchCond
    
    if(!$global:MuM_FilePropDefs){
        $global:MuM_FilePropDefs = $Vault.PropertyService.GetPropertyDefinitionsByEntityClassId("FILE")
    }

    $propNames = @("Name") #Suchfelder
    $propDefIds = @{}

    foreach($name in $propNames) {
        $propDef = $global:MuM_FilePropDefs | Where-Object { $_.SysName -eq $name }
    }
    $srchCond.PropDefId = $propDef.Id
    $srchCond.SrchOper = 3 #Exakt
    $srchCond.SrchTxt = $SearchName
    $srchCond.PropTyp = [Autodesk.Connectivity.WebServices.PropertySearchType]::SingleProperty
    $srchCond.SrchRule = [Autodesk.Connectivity.WebServices.SearchRuleType]::Must
    $srchConds[0] = $srchCond
    $srchSort = New-Object autodesk.Connectivity.WebServices.SrchSort
    $searchStatus = New-Object autodesk.Connectivity.WebServices.SrchStatus
    $bookmark = ""
    $SearchResult = $vault.DocumentService.FindFilesBySearchConditions($srchConds,$null, $null,$true,$true,[ref]$bookmark,[ref]$searchStatus)

    return $SearchResult
}

#Navigiert zu einem bestimmten Objekt im Vault
function MuM_GoToVaultLocationByPath {
    param(
        [Parameter(Mandatory=$true)]
        $path,
        $SelectionTypeId)
    
    $SelectionTypeId = [Autodesk.Connectivity.Explorer.Extensibility.SelectionTypeId]::$SelectionTypeId
       
    $location = New-Object Autodesk.Connectivity.Explorer.Extensibility.LocationContext $SelectionTypeId, $path
    $vaultContext.GoToLocation = $location
}

#Aktuell gewählte Objekte im Vault Explorer
$currentSelected = $vaultContext.CurrentSelectionSet[0]
$currentSelectedMasterId = $currentSelected.Id
#$currentSelectedMasterId = "153336"

#Aktuellsten File Objekt per API holen
$LatestFile = $vault.DocumentService.GetLatestFileByMasterId($currentSelectedMasterId)

if(!$global:MuM_FilePropDefs){
    $global:MuM_FilePropDefs = $Vault.PropertyService.GetPropertyDefinitionsByEntityClassId("FILE")
}

#Eigenschaft mit den Anzeigenamen raussuchen (in der Custom.ps1 konfigurierbar)
$PropDef_ReplacedBy = $global:MuM_FilePropDefs | Where-Object { $_.DispName -eq $DispName}

#Wert aus den Eigenschaften der Datei auslesen	
$EntIDs = @()
$EntIDs += $LatestFile.Id
$PropDefIDs = @()
$PropDefIDs += $PropDef_ReplacedBy.Id
$mProp = $vault.PropertyService.GetProperties("FILE",$EntIDs, $PropDefIDs)
$NavValue = $mProp[0].Val

#Prüfen ob ein Wert hinterlegt ist
If ($NavValue -eq $null) 
{ 
    MuM_ShowMessageBox -Message "Es ist kein Ziel definiert" -icon Error
    return
}

$SearchResult = MuM_SearchFileByExactName -SearchName $NavValue

If (!$SearchResult) 
{ 
    MuM_ShowMessageBox -message "Datei mit den Name $NavValue  konnte nicht gefunden werden." -icon Information
    return
}

#Pfad zusammenstellen
$folderId = $SearchResult[0].FolderId
$fileName = $SearchResult[0].Name

$folder = $vault.DocumentService.GetFolderById($folderId)
$path=$folder.FullName+"/"+$fileName

MuM_GoToVaultLocationByPath -path $path -SelectionTypeId "File"