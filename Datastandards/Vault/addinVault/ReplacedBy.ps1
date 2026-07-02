function MuM_ReplacedBy_PerformSearch {
    $SearchText = $dsWindow.FindName("SearchText").Text
    
    $SearchResult = MuM_ReplacedBy_BasicFileSearch -seachText $SearchText
    #Versteckte und Unsichtbare Elemente rausfiltern
    $SearchResult = $SearchResult.Result | Where-Object { $_.Cloaked -eq $false -and $_.Hidden -eq $false} 

    if($SearchResult.count -gt 0){   
 
        $files = @()
        foreach($result in $SearchResult){
            #alle Properties der Datei holen
            $file = MuM_GetFilePropsByFileId -ID $result.Id
            
            $files += $file
        }
        $dsWindow.FindName("SearchData").ItemsSource = $files #$SearchResult.Result               
        $dsWindow.FindName("OkButton").IsEnabled = $true
    }else{
        $dsWindow.FindName("SearchData").ItemsSource = $null
        $dsWindow.FindName("OkButton").IsEnabled = $false
    }
}

function MuM_ReplacedBy_BasicFileSearch {
    param($seachText)
         
    $srchConds = New-Object autodesk.Connectivity.WebServices.SrchCond[] 1
    $srchCond = New-Object autodesk.Connectivity.WebServices.SrchCond
    $srchCond.PropDefId = $null
    $srchCond.SrchOper = 1 #Contains
    $srchCond.SrchTxt = $seachText
    $srchCond.PropTyp = [Autodesk.Connectivity.WebServices.PropertySearchType]::AllProperties
    $srchCond.SrchRule = [Autodesk.Connectivity.WebServices.SearchRuleType]::Must
    $srchConds[0] = $srchCond
    
    #Sortierung der Suche
    $srchSort = New-Object autodesk.Connectivity.WebServices.SrchSort
    $AllPropDefs = $vault.PropertyService.GetPropertyDefinitionsByEntityClassId($null)   
    $propDef = $AllPropDefs | Where-Object { $_.SysName -eq "Name" }   
    $srchSort.PropDefId = $propDef.Id
    $srchSort.SortAsc = $true #Aufsteigend
    
    $searchStatus = New-Object autodesk.Connectivity.WebServices.SrchStatus
    $bookmark = ""
    $SearchResult = $vault.DocumentService.FindFilesBySearchConditions($srchConds,$srchSort, $null,$true,$true,[ref]$bookmark,[ref]$searchStatus)
    
    $result = @{"Result"=$SearchResult;"Bookmark"=$bookmark }
    
    return $result
}

#Fügt einen Job zur Warteschleife hinzu
function MuM_ReplacedBy_addJob {
    $FullFilePath = $Prop["_FilePath"].Value + "/" + $Prop["_FileName"].Value + $Prop["_FileExt"].Value      
    
    $ReplacedBy = $dsWindow.FindName("SearchData").SelectedItem 
    
    #File Objekt über die API holen
    $File = $vault.documentService.FindLatestFilesByPaths($FullFilePath)
    
    $jobParams = New-Object Autodesk.Connectivity.WebServices.JobParam[] 5
	
    $jobParams[0] = New-Object Autodesk.Connectivity.WebServices.JobParam
    $jobParams[0].Name = "EntityId"
    $jobParams[0].Val = $File[0].MasterId
		  
    $jobParams[1] = New-Object Autodesk.Connectivity.WebServices.JobParam
    $jobParams[1].Name = "EntityClassId"
    $jobParams[1].Val = "FILE"
    
    $jobParams[2] = New-Object Autodesk.Connectivity.WebServices.JobParam
    $jobParams[2].Name = "ReplacedByFileId"
    $jobParams[2].Val = $ReplacedBy.ID
    
    $jobParams[3] = New-Object Autodesk.Connectivity.WebServices.JobParam
    $jobParams[3].Name = "MuM_ReplacedByPropName"
    $jobParams[3].Val = $global:MuM_ReplacedByPropName
    
    $jobParams[4] = New-Object Autodesk.Connectivity.WebServices.JobParam
    $jobParams[4].Name = "MuM_ReplacementForPropName"
    $jobParams[4].Val = $global:MuM_ReplacementForPropName
		
    $text = "Manuell hinzugefügt | Ersetzt durch eintragen für $($Prop["_FileName"].Value)"
    $vault.JobService.AddJob("MuM.pro_AKTIV.AssignReplacedBy",$text,$jobParams,10)
    
    #Dialog schließen
    $dsWindow.close()
}