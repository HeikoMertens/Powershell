<#    
    Anmelden über powerVault ($vault als Rückgabe)
    powerVault\Open-VaultConnection -Vault "MuM - Vault pro AKTIV" -Server "localhost" -User "Administrator" -Password ""
#>

#region Custom Dateien laden

#Globale PowerShell Datei laden (stellt weitere Funktionen zur Verfügung die übergreifend für Vault und CAD nutzbar sind)
#MuM.Custom wird ebenfalls geladen
$vdsInstallDir = "$env:ProgramData\Autodesk\Vault 2019\Extensions\DataStandard"
@("MuM","MuM.Custom" ) | ForEach-Object {
    $customFiles = Get-ChildItem -Path "$vdsInstallDir\$_" -Filter *.ps1
    $customFiles | ForEach-Object {
        . $_.FullName
    }
}
#endregion

#this function will be called to check if the Ok button can be enabled
#Führt die Funktion Validate aus

function ActivateOkButton
{
    #Die Rückgabe aus Validate steuert ob der Ok Button aktiviert ist
    return Validate;
}


# sample validation function
# finds all function definition with names beginning with
# ValidateFile, ValidateFolder and ValidateTask respectively
# these funcions should return a boolean value, $true if the Property is valid
# $false otherwise
# As soon as one property validation function returns $false the entire Validate function will return $false
function Validate
{
    #$dsDiag.Trace("<< Validate wird ausgeführt...")

    #$dsDiag.Trace("Validate")
    $MuM_DSWindowName = $dsWindow.Name
    switch($MuM_DSWindowName)
    {
        "FileWindow"
        {
            foreach ($func in Get-ChildItem function:ValidateFile*) { if(!(&$func)) { return $false } }
            return $true
        }
        "FolderWindow"
        {
            foreach ($func in Get-ChildItem function:ValidateFolder*) { if(!(&$func)) { return $false } }
            return $true
        }
        {($_ -like "CustomObject*")}
        {
            foreach ($func in Get-ChildItem function:ValidateCustomObject*) { if(!(&$func)) { return $false } }
            return $true
        }
        default { return $true }
    }
        
    #$dsDiag.Trace(">> Validate beendet")
}

# sample validation function for the Title property
# if the Title is empty the validation will fail
function ValidateFileTitle
{
    #if($Prop["_XLTN_TITLE"].Value) { return $true}
    return $true
}

# sample validation function for the FileName property
# if the File Name is empty the validation will fail
function ValidateFileName
{
    if($Prop["_FileName"].Value -or !$dsWindow.FindName("DSNumSchmsCtrl").NumSchmFieldsEmpty)
    {
        return $true
    }
    return $false
}


# Überprüft den Ordnernamen
function ValidateFolderName
{   
    # Wenn das Feld FOLDERNAME nicht sichtbar ist -> Ok
    if($dsWindow.Findname("FOLDERNAME").Visibility -ne "Visible"){
        return $true
    }

    # Wenn ein Wert eingetragen ist UND der Wert mit der Funktion MuM_CheckFolderName überprüft wurde -> Ok
    if($Prop["_FolderName"].Value -and (MuM_CheckFolderName -eq $true))
    {
        return $true
    }
    return $false
}

# Überprüft den Namen eines CustomObjects
function ValidateCustomObjectName
{
    if($Prop["_CustomObjectName"].Value -or !$dsWindow.FindName("DSNumSchmsCtrl").NumSchmFieldsEmpty)
    {
        return $true
    }
    return $false
}

function InitializeTabWindow
{
    #$dsDiag.Clear()
    #$dsDiag.ShowLog()
    #$dsDiag.Inspect()
    #$dsDiag.Trace("<< InitializeTabWindow wird ausgeführt")

    MuM_AdditionalFunction -OriginalName "InitializeTabWindow"

    #$dsDiag.Trace(">> InitializeTabWindow beendet")
}

function InitializeWindow
{	
    #$dsDiag.Clear()
    #$dsDiag.ShowLog()
    #$dsDiag.inspect()
	
    #$dsDiag.Trace("<< InitializeWindow wird ausgeführt")

    
    # DataContext global zur Verfügung stellen
    $global:MuM_DSDataContext = $dsWindow.DataContext

    # WindowName global zur Verfügung stellen
    $global:MuM_DSWindowName = $dsWindow.Name

    # Standardeinstellungen aus der Custom.ps1 laden
    MuM_SetDefaultSettings

    MuM_AdditionalFunction -OriginalName "InitializeWindow_Start"

    # Globale Event Handler
    MuM_EventHandler_Category #Listenfeld für Kategorien überwachen
    MuM_EventHandler_NumSchm #Listenfeld für das Nummernschema überwachen

    #OnPostCloseDialog für Vault (bietet VDS im Standard nicht)
    $dsWindow.Add_Closed({
        if($dsWindow.DialogResult) {
            #Ok Button wurde geklickt
            MuM_OnPostCloseDialog
        }
        else {
            #Cancel Button wurde geklickt
        }
    })

    switch($MuM_DSWindowName)
    {
        "FileWindow"
        {
            #Globale Variablen ermitteln
            $global:MuM_Folder = MuM_GetFolderObjectByPath -Path "$($Prop["_FilePath"].Value)"
            $global:MuM_FolderProps = MuM_GetFolderPropsByFolderId -FolderID $global:MuM_Folder.ID
            
            $dsWindow.Title = SetWindowTitle $UIString["LBL24"] $UIString["LBL25"] $Prop["_FileName"].Value

            if ($Prop["_CreateMode"].Value)
            {
                #Die ComboBox Template auf Änderungen überwachen
                $dsWindow.FindName("TemplateCB").add_SelectionChanged({
                        MuM_OnTemplateChanged
                })
            }
            if($Prop["_EditMode"].Value){
                # Prüfen ob die Datei ausgecheckt ist
                if($Prop["_XLTN_CHECKED OUT BY"].Value){
                    $dsWindow.FindName("DSDynCatPropGrid").IsEnabled = $false
                }
            }			
        }
        "FolderWindow"
        {	
            #Globale Variablen ermitteln
            $global:MuM_Folder = MuM_GetFolderObjectByPath -Path "$($Prop["_FolderPath"].Value)"
            $global:MuM_FolderProps = MuM_GetFolderPropsByFolderId -FolderID $global:MuM_Folder.ID

            # Fenstertitel festlegen
            $dsWindow.Title = SetWindowTitle $UIString["LBL29"] $UIString["LBL30"] $Prop["_FolderName"].Value
			
            if ($Prop["_CreateMode"].Value)
            {		
                MuM_GetFolderTemplates
                
                #MuM_SetFolderCategory -defaultFolderCat $global:MuM_defaultFolderCat #Legt die Default Kategorie in der ComboBox fest
				
                $dsWindow.Findname("NumSchms").Visibility = "collapsed" #Steuerfelder für den Nummerngenerator ausblenden (default). Wird durch die Funktion MuM_ActivateNumScheme bei bedarf wieder eingeblendet
				
            }
            if($Prop["_EditMode"].Value){
                $dsWindow.Findname("NumSchms").Visibility = "collapsed" #Steuerfelder für den Nummerngenerator ausblenden (default)
            }

			
        }
        {($_ -like "CustomObject*")}
        {
            #rules applying for Custom Object
            $dsWindow.Title = SetWindowTitle $UIString["LBL61"] $UIString["LBL62"] $Prop["_CustomObjectName"].Value
            if ($Prop["_CreateMode"].Value)
            {
                $dsWindow.Findname("NumSchms").Visibility = "collapsed" #Steuerfelder für den Nummerngenerator ausblenden (default). Wird durch die Funktion MuM_ActivateNumScheme bei bedarf wieder eingeblendet             		
            }
            if($Prop["_EditMode"].Value){
                $dsWindow.Findname("NumSchms").Visibility = "collapsed" #Steuerfelder für den Nummerngenerator ausblenden (default)
            }
        }
    }

    MuM_AdditionalFunction -OriginalName "InitializeWindow_End"
    #$dsDiag.inspect()
    #$dsDiag.Trace(">> InitializeWindow beendet")
}

# Fügt den Masken einen Titel hinzu
function SetWindowTitle($newFile, $editFile, $name)
{
    #$dsDiag.Trace("<< SetWindowTitle wird ausgeführt...")
    if ($Prop["_CreateMode"].Value)
    {
        $windowTitle = $newFile		
    }
    elseif ($Prop["_EditMode"].Value)
    {
        $windowTitle = "$($editFile) - $($name)"
    }
    elseif ($Prop["_ReadOnly"].Value)
    {
        $windowTitle = "$($editFile) - $($name)$($UIString["LBL26"])"
    }
    #$dsDiag.Trace(">> SetWindowTitle wird beendet")
		
    return $windowTitle
}

# Wird ausgeführt wenn der Benutzer sich anmeldet
function OnLogOn
{
    MuM_RequirementsCheck
    #$vaultUsername can be used to get the username, which is used in Vault on login
    MuM_AdditionalFunction -OriginalName "OnLogOn"

}

# Wird ausgeführt wenn der Benutzer sich abmeldet
function OnLogOff
{
    MuM_AdditionalFunction -OriginalName "OnLogOff"
}

# Grund dieser Funktion ist mir aktuell nicht bekannt (Standard VDS 2019 Funktion)
function GetTitleWindow
{
    #$dsDiag.Trace("<< GetTitleWindow wird ausgeführt...")
    $message = "Autodesk Data Standard - Create/Edit "+$Prop["_FileName"]
    #$dsDiag.Trace(">> GetTitleWindow wird beendet")
    return $message
}

# Wird ausgeführt wenn die Auswahl verändert wird (z.B. eine neue Datei wird selektiert)
function OnTabContextChanged
{
    #$dsDiag.Trace("<< OnTabContextChanged wird ausgeführt...")

    MuM_AdditionalFunction -OriginalName "OnTabContextChanged"

    $xamlFile = [System.IO.Path]::GetFileName($VaultContext.UserControl.XamlFile)
	
    if ($VaultContext.SelectedObject.TypeId.SelectionContext -eq "FileMaster" -and $xamlFile -eq "CAD BOM.xaml")
    {
        $fileMasterId = $vaultContext.SelectedObject.Id
        $file = $vault.DocumentService.GetLatestFileByMasterId($fileMasterId)
        $bom = @(GetFileBOM($file.id))
        $dsWindow.FindName("bomList").ItemsSource = $bom
    }
    if ($VaultContext.SelectedObject.TypeId.SelectionContext -eq "ItemMaster" -and $xamlFile -eq "Associated Files.xaml")
    {
        $items = $vault.ItemService.GetItemsByIds(@($vaultContext.SelectedObject.Id))
        $item = $items[0]
        $itemids = @($item.Id)
        $assocFiles = @(GetAssociatedFiles $itemids $([System.IO.Path]::GetDirectoryName($VaultContext.UserControl.XamlFile)))
        $dsWindow.FindName("AssoicatedFiles").ItemsSource = $assocFiles
    }
    if ($VaultContext.SelectedObject.TypeId.SelectionContext -eq "ItemMaster" -and $xamlFile -eq "SAP_log.xaml")
    {
        $items = $vault.ItemService.GetItemsByIds(@($vaultContext.SelectedObject.Id))
        $item = $items[0]
        $dsWindow.FindName("Logtext").Text=GetLogInfos $item
    }
    #$dsDiag.Trace(">> OnTabContextChanged beendet")
}

function GetNewCustomObjectName
{
    #$dsDiag.Trace(">> GetNewCustomObjectName")
    if($dsWindow.FindName("DSNumSchmsCtrl").NumSchmFieldsEmpty)
    {	
        #$dsDiag.Trace("read text from TextBox CUSTOMOBJECTNAME")
        $customObjectName = $dsWindow.FindName("CUSTOMOBJECTNAME").Text
        #$dsDiag.Trace("customObjectName = $customObjectName")
    }
    else{
        #$dsDiag.Trace("-> GenerateNumber")
        $customObjectName = $Prop["_GeneratedNumber"].Value
        #$dsDiag.Trace("customObjectName = $customObjectName")
    }
    #$dsDiag.Trace("<< GetNewCustomObjectName $customObjectName")
    return $customObjectName.Trim()
}


# Ermittelt nach dem Klick auf OK den Dateinamen (entweder aus Nummerngenerator oder aus manueller Eingabe)
function GetNewFileName
{
    #$dsDiag.Trace(">> GetNewFileName")
    if($dsWindow.FindName("DSNumSchmsCtrl").NumSchmFieldsEmpty)
    {	
        #$dsDiag.Trace("read text from TextBox FILENAME")
        $fileName = $dsWindow.FindName("FILENAME").Text
        #$dsDiag.Trace("fileName = $fileName")
    }
    else{
        #$dsDiag.Trace("-> GenerateNumber")
        $fileName = $Prop["_GeneratedNumber"].Value
        #$dsDiag.Trace("fileName = $fileName")
    }

    #Sicherstellen das kein Freizeichen am Ende steht
    $fileName = $fileName.Trim()

    #Dateierweiterung anhängen
    $newfileName = $fileName + $Prop["_FileExt"].Value

    #Teilenummer entsprechend des Dateinamens festlegen sofern keine Teilenummer durch den Benutzer eingegeben wurde
    If($Prop["_XLTN_PARTNUMBER"] -and $Prop["_XLTN_PARTNUMBER"].Value -eq $null) {
            $Prop["_XLTN_PARTNUMBER"].Value = $fileName
    }

    #$dsDiag.Trace("<< GetNewFileName $newfileName")
    return $newfileName
}

# Ermittelt nach dem Klick auf OK den Ordnernamen (entweder aus Nummerngenerator oder aus manueller Eingabe)
function GetNewFolderName
{
    if($MuM_DSWindowName -eq "FolderWindow"){
        #$dsDiag.Trace("<< GetNewFolderName wird ausgeführt...")
        if($dsWindow.FindName("DSNumSchmsCtrl").NumSchmFieldsEmpty)
        {	
            #$dsDiag.Trace("read text from TextBox FOLDERNAME")
            $folderName = $dsWindow.FindName("FOLDERNAME").Text
            #$dsDiag.Trace("folderName = $folderName")
        }
        else{
            #$dsDiag.Trace("-> GenerateNumber")
            $folderName = $Prop["_GeneratedNumber"].Value
            #$dsDiag.Trace("folderName = $folderName")
        }
        #$dsDiag.Trace(">> GetNewFolderName beendet")
        return $folderName.Trim()
    }   
}

# This function can be used to force a specific folder when using "New Standard File" or "New Standard Folder" functions.
# If an empty string is returned the selected folder is used
# ! Do not remove the function
function GetParentFolderName
{
    $folderName = ""
    return $folderName
}

# Liefert die verfügbaren Kategorien differenziert nach WindowName
function GetCategories {
	    
    #$dsDiag.Trace("<< GetCategories wird ausgeführt")  

    if ($dsWindow.Name -eq "FileWindow")
    {
        $Categories = $vault.CategoryService.GetCategoriesByEntityClassId("FILE", $true)
    }
    if ($dsWindow.Name -eq "FolderWindow")
    {
        $Categories = $vault.CategoryService.GetCategoriesByEntityClassId("FLDR", $true)
        #Kategorieauswahl in der custom.ps1 filtern sofern die entsprechende Funktion aktiviert / vorhanden ist
        if(MuM_CheckFunction -FunctionName "MuM_FilterFolderCategories"){
            if($MuM_FilterFolderCategories -eq $true -and $Prop["_CreateMode"].Value){
                $Categories = MuM_FilterFolderCategories -Categories $Categories
            }
        }
        
        MuM_SetFolderCategory -Categories @($Categories)
    }
    if ($dsWindow.Name -like "CustomObject*")
    {
        $Categories = $vault.CategoryService.GetCategoriesByEntityClassId("CUSTENT", $true)
        
        #Kategorieauswahl in der custom.ps1 filtern sofern die entsprechende Funktion aktiviert / vorhanden ist
        if(MuM_CheckFunction -FunctionName "MuM_FilterCustomObjectCategories"){
            if($Prop["_CreateMode"].Value){
                $Categories = MuM_FilterCustomObjectCategories -Categories $Categories
            }
        }
        
        MuM_SetCustomObjectCategory -Categories @($Categories)
    }
	   
    #$dsDiag.Trace(">> GetCategories wird beendet")

    return $Categories
}

# Liefert die verfügbaren Nummernschemas zurück
function GetNumSchms
{
    if ($Prop["_CreateMode"].Value)
    {
        #$dsDiag.Trace(">> GetNumSchms wird ausgeführt")
        try
        {
            [System.Collections.ArrayList]$global:numSchems = @($vault.DocumentService.GetNumberingSchemesByType('Activated'))
            if ($numSchems.Count -gt 1)
            {
                $global:numSchems = $numSchems | Sort-Object -Property IsDflt -Descending

                $noneNumSchm = New-Object 'Autodesk.Connectivity.WebServices.NumSchm'
                $noneNumSchm.Name = "No Number"
                $global:numSchems.Add($noneNumSchm) | Out-Null


            }

            # Nummernschema ComboxBox aktivieren sofern bedarf (Folder und CustomObjects)
            MuM_ActivateNumScheme

            if($dsWindow.Name -eq "FileWindow"){
                $global:numSchems = @(MuM_FilterObjects -Objects $numSchems -ValidObjects $global:MuM_NewDocNumSchems)
            }

            # VorgabeNummernschema festlegen
            MuM_setDefaultNumSchm
            #$dsDiag.Trace(">> GetNumSchms wird beendet")			    
        }
        catch [System.Exception]
        {	
            #$dsDiag.Trace(">> GetNumSchms wird beendet")
            return	
            #[System.Windows.MessageBox]::Show($error)
        }
    }   
    return $global:numSchems	
}


#Workaround for Property names containing round brackets
function ItemTitle
{
    if ($Prop)
    {
        $dsDiag.Trace("ItemTitle wird ausgeführt")
        $val = $Prop["_XLTN_TITLE_ITEM_CO"].Value
        $dsDiag.Trace("$val")
        return $val
    }
}

#Xaml fails to parse
function ItemDescription
{
    if($Prop)#Tab gets loaded before the SelectionChanged event gets fired resulting with null Prop. Happens when the vault is started with Change Order as the last view.
    {
        $dsDiag.Trace("ItemDescription wird ausgeführt")
        $val = $Prop["_XLTN_DESCRIPTION_ITEM_CO"].Value
        return $val
    }
}



# Überwacht die Eigenschaft _Category auf Änderungen
function MuM_EventHandler_Category {
    #$dsDiag.Trace("<< MuM_EventHandler_Category wird ausgeführt..")
	
    $Prop["_Category"].add_PropertyChanged({
            if ($_.PropertyName -eq "Value")
            {
                #$dsDiag.Trace("Prop[_Category] geändert: $($Prop["_Category"].Value)")
                MuM_AdditionalFunction -OriginalName "MuM_OnCategoryChanged"
			
                if($MuM_DSWindowName -eq "FolderWindow"){
                    MuM_ActivateNumScheme

                    MuM_GetFolderTemplates
                }

                if($MuM_DSWindowName -like "CustomObject*"){
                    MuM_ActivateNumScheme
                }
            }				
    })
	
    #$dsDiag.Trace(">> MuM_EventHandler_Category beendet")
}

# Überwacht die Eigenschaft _NumSchm auf Änderungen
function MuM_EventHandler_NumSchm {
    #$dsDiag.Trace("<< MuM_EventHandler_NumSchm wird ausgeführt..")
	
    $Prop["_NumSchm"].add_PropertyChanged({
            if ($_.PropertyName -eq "Value")
            {
                #$dsDiag.Trace("Prop[_NumSchm] geändert: $($Prop["_NumSchm"].Value)")
            }				
    })	
    #$dsDiag.Trace(">> MuM_EventHandler_NumSchm beendet")
}

# Prüft ob der Ordnername Windows Konform ist
function MuM_CheckFolderName {
    if((MuM_Check4WindowsConformity -Text $Prop["_FolderName"].Value) -eq $false){
        $dsWindow.FindName("FOLDERNAME").ToolTip = "Die Sonderzeichen \/:*?<>| sind nicht erlaubt"
        $dsWindow.FindName("FOLDERNAME").Background = "red"
        
        return $false
    }else{
        $dsWindow.FindName("FOLDERNAME").ToolTip = "Ordnernamen"
        $dsWindow.FindName("FOLDERNAME").Background = "#FFFFF6E4"
    }

    return $true
}


# Aktiviert den Nummerngenerator nach unterschiedlichen kritierien.
# Wird bei jedem wechsel des Kategorie Listenfeldes ausgeführt
function MuM_ActivateNumScheme {
	
    if($MuM_DSWindowName -eq "FolderWindow" -or $MuM_DSWindowName -like "CustomObject*"){
        #$dsDiag.Trace("<< MuM_ActivateNumScheme gestartet")
	
        $folderName = $dsWindow.Findname("FOLDERNAME")
        $CustomObjectName = $dsWindow.Findname("CUSTOMOBJECTNAME")

        # Wenn der Kategoriename auch als Nummernschemaname zur Verfügung steht wird der Nummerngenerator aktiviert
        $ValidNumScheme = $global:numSchems | Where-Object {$_.Name -eq $Prop["_Category"].Value}
  
        if($ValidNumScheme){
            #$dsDiag.Trace("Valid Num Schem")

            $Prop["_NumSchm"].Value = $Prop["_Category"].Value
            $dsWindow.Findname("NumSchms").Visibility = "visible"
            $dsWindow.Findname("NumSchms").IsEnabled = $false


            if($folderName){
                $folderName.Visibility = "collapsed"
            }

            if($CustomObjectName){
                $CustomObjectName.Visibility = "collapsed"
            }


        }else{
            $dsWindow.Findname("NumSchms").Visibility = "collapsed"

            if($folderName){
                $folderName.Visibility = "visible"
                $Prop["_NumSchm"].Value = "No Number"
            }

            if($CustomObjectName){
                $CustomObjectName.Visibility = "visible"
            }
        }
	
        #$dsDiag.Trace(">> MuM_ActivateNumScheme beendet")
    }
}

# Legt den Ausgangswert im Listenfeld Kategorie für Neue Ordner fest
function MuM_SetFolderCategory {
    param([Parameter(Mandatory=$true)]
    $categories)
    	
    if($Prop["_CreateMode"].Value){
        #$dsDiag.Trace("<< MuM_SetFolderCategory wird ausgeführt..")

        if($categories.count -eq 1){
            $Prop["_Category"].Value = $categories.Name
        }else{
            $Prop["_Category"].Value = $global:MuM_defaultFolderCat
        }
        
        #$dsDiag.Trace(">> MuM_SetFolderCategory beendet")
    }

    return
}

# Legt den Ausgangswert im Listenfeld Kategorie für Custom Objects fest
function MuM_SetCustomObjectCategory {  
    param([Parameter(Mandatory=$true)]
    $categories)
    
    if($Prop["_CreateMode"].Value){
        #$dsDiag.Trace("<< MuM_SetCustomObjectCategory wird ausgeführt..")

        if($categories.count -eq 1){
            $Prop["_Category"].Value = $categories.Name
        }else{
            $Prop["_Category"].Value = $global:MuM_defaultCustomObjectCat
        }
        
        #$dsDiag.Trace(">> MuM_SetCustomObjectCategory beendet")
    }
    return   
}

# Legt das Standardnummernschema bei "Neue Standard Datei..." fest
function MuM_setDefaultNumSchm {
    if($MuM_DSWindowName -eq "FileWindow"){
        #$dsDiag.Trace("<< MuM_setDefaultNumSchm gestartet")	
	
        # Wenn es mehr als ein Nummernschema gibt...
        if ($numSchems.Count -gt 1)
        {
            #Standard Nummerschema festlegen (wird in der Custom.ps1 definiert)
            $dsWindow.FindName("NumSchms").SelectedValue = $global:MuM_defaultNumSchm

            #Prüfen ob das eingestellte Nummernschema in der Vault Konfiguration existiert
            $check = $numSchems | Where-Object {$_.Name -eq $global:MuM_defaultNumSchm}
				
            if(!$check){
                MuM_ShowMessageBox -Message "Nummernschema $($global:MuM_defaultNumSchm) wurden nicht gefunden. Stellen Sie das korrekte Nummernschema in der custom.ps1 ein." -icon Error
            }
        }else{
            #Wenn es nur ein aktives Nummernschema gibt...
            $dsWindow.FindName("NumSchms").SelectedIndex = 0
            $dsWindow.FindName("NumSchms").IsEnabled = $false
        }
	
        #$dsDiag.Trace(">> MuM_setDefaultNumSchm beendet")
    }
}

# Liest den Template Ordner aus Vault aus und gibt den Inhalt wieder
function MuM_TemplateFolders
{
    $MuM_TemplatePath = MuM_preparePath -path $global:MuM_TemplatePath
    #$dsDiag.Trace("<< MuM_TemplateFolders gestartet")
    try{
        $folder = $vault.DocumentService.GetFolderByPath($MuM_TemplatePath)
    }Catch{

        MuM_ShowMessageBox -Message "Vorlagenordner $($MuM_TemplatePath) wurden nicht gefunden. Stellen Sie den korrekten Pfad in der custom.ps1 ein." -icon Error
        return 
    }
	
    $folders = $vault.DocumentService.GetFoldersByParentId($folder.Id, $false)
    #Nur Ordner anzeigen die dem Benutzer auch angezeigt werden dürfen
    $folders = $folders | Where-Object {$_.Cloaked -eq $false}
	   
    #$dsDiag.Trace(">> MuM_TemplateFolders beendet")
    return $folders 
}

# Wird immer ausgeführt wenn die ComboBox Vorlage verändert wird
# Übernimmt die Kategorie der Vorlage für die neue Datei
function MuM_OnTemplateChanged {	
    #$dsDiag.Trace("<< MuM_OnTemplateChanged gestartet")

    $path = $MuM_DSDataContext.TemplatePath
    $file = $MuM_DSDataContext.SelectedTemplate
    
    #$dsDiag.Trace("Vorlagenpfad: $path")
    #$dsDiag.Trace("Vorlagendatei: $file")

    $template = $path + "/" + $file
    $folder = $vault.DocumentService.GetFolderByPath($path)
    $files = $vault.DocumentService.GetLatestFilesByFolderId($folder.Id,$false)
    $file = $files | Where-Object { $_.Name -eq $file }
	
    #Kategorie festlegen
    $Prop["_Category"].Value = $file.Cat.CatName

    #ComboBox ausschalten
    $dsWindow.FindName("Categories").IsEnabled = $false
    
    #Alle Eigenschaften der gewählten Vorlage abrufen und global zur Verfügung stellen
    $global:MuM_selectedTemplate = $vault.DocumentService.FindLatestFilesByPaths("$template")
    $global:MuM_selectedTemplateProps = MuM_GetFilePropsByFileId -ID $MuM_selectedTemplate.Id

    MuM_AdditionalFunction -OriginalName "MuM_OnTemplateChanged"
    #$dsDiag.Trace(">> MuM_OnTemplateChanged beendet")
}
#endregion
 
#Liefert die verfügbaren Ordnervorlagen aus der Vault Konfiguration
Function MuM_GetFolderTemplates {
    
    #ComboBox ausblenden = default
    $dsWindow.FindName("FolderTemplate").Visibility = "collapsed"

    #Pfad aufbereiten (falls eine fehlerhafte Angabe in der Custom.ps1 getätigt wurde)
    $MuM_FolderTemplatePath = MuM_preparePath -path $global:MuM_FolderTemplatePath

    if($Prop["_CreateMode"].Value){
        $dsDiag.Trace("<< MuM_GetFolderTemplates wird ausgeführt")
        try {
            $designsFolder = $vault.DocumentService.GetFolderByPath("$MuM_FolderTemplatePath")
            $templateFolders = $vault.DocumentService.GetFoldersByParentId($designsFolder.Id,$false)
     
            $ValidTemplates = @()
     
            if($templateFolders){          
                $ValidTemplates = $templateFolders | Where-Object {$_.Cat.CatName -eq $Prop["_Category"].Value}
            }

            #Wenn es Ordnervorlagen mit der passenden Kategorie gibt -> Anbieten
            if($ValidTemplates){
                $dsDiag.Trace("$($ValidTemplates.count) Ordnervorlage(n) gefunden")
            
                #Neues Objekt bestehend aus dem Name und dem FullName erstellen
                $ret = @()
                foreach($ValidTemplate in $ValidTemplates)
                {
                    $f = New-Object PSObject -Property @{ Name = $ValidTemplate.Name; FullName=$ValidTemplate.FullName }	
                    $ret += $f
                }
                #Einen leeren Eintrag hinzufügen (Damit auch ohne Vorlage gearbeitet werden kann)
                $ret += New-Object PSObject -Property @{ Name = ""; FullName="" }
            
                $dsWindow.FindName("FolderTemplate").Visibility = "Visible"            
            }else{
                $dsDiag.Trace("Keine Ordnervorlagen gefunden")
                #$dsWindow.FindName("FolderTemplate").Visibility = "collapsed"
            }
        }Catch{
            $dsDiag.Trace("Fehler beim abrufen der verfügbaren Ordnervorlagen in $MuM_FolderTemplatePath")
            $dsWindow.FindName("FolderTemplate").Visibility = "collapsed"
        }

        #Die ItemSource aktualisieren
        $dsWindow.FindName("FolderTemplate").ItemsSource = @($ret)
        #$dsWindow.FindName("FolderTemplate").ItemsSource = ""
        $dsDiag.Trace(">> MuM_GetFolderTemplates beendet")
    
    
        return $ret     
    }
}

#Wird beim beenden der Vault Dialoge ausgeführt (aktuell keine Funktion)
function MuM_OnPostCloseDialog()
{
    MuM_AdditionalFunction -OriginalName "MuM_OnPostCloseDialog"
}

# Kann mit dem Tastenkürzel STRG+I aufgerufen werden
function MuM_AnalysisService {

    $_CreateMode = $Prop["_CreateMode"].Value
    $_EditMode = $Prop["_EditMode"].Value
    $_FileExt  = $Prop["_FileExt"].Value
    $_Provider = $Prop["Provider"].Value
    $_CustomObjectName = $Prop["_CustomObjectDefName"].Value
    
    #Kontext auswärten und Inhalt anzeigen
    switch($VaultContext.SelectedObject.TypeId.SelectionContext){
        "FileMaster"{
            $_fileMasterId = $vaultContext.SelectedObject.Id
            $_file = $vault.DocumentService.GetLatestFileByMasterId($_fileMasterId)     
        }
        "ItemMaster"{
            $_items = $vault.ItemService.GetItemsByIds(@($vaultContext.SelectedObject.Id))
            $_item = $items[0]
        }
        default{
        }   

    }
    
    $dsDiag.Inspect()

}