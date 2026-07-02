<#
        Die Vault\Custom.ps1 enthält Umgebungspezifische Anpassungen sowie die jeweiligen Grundeinstellungen für diese Umgebung

        VDS und pro AKTIV Standardfunktionen mit Additional Functionen erweitert werden.
        Zusützliche Kundenspezifische Funktionen werden als Custom_Function bezeichnet und werden in der Region Custom_Functions abgelegt
#>

# Grundeinstellungen
#region DefaultSettings
Function MuM_SetDefaultSettings {
    #$dsDiag.Trace(">> Grundeinstellungen werden geladen...")

    # Verfügbare Nummernschemen bei dem Befehl "Neue Standard Datei..."
    $global:MuM_NewDocNumSchems = @("Vault Dokumente")
    
    # Vorgabe Nummernschema für "Neue Standard Datei..." (nur relevant wenn es mehrere gibt) 
    $global:MuM_defaultNumSchm = "Vault Dokumente"

    # Vorlagenpfad für "Neue Standard Datei..."
    $global:MuM_TemplatePath = "$/Verwaltung/DS-Vorlagen"

    # Vorlagenpfad für "Neue Standard Ordner..."
    $global:MuM_FolderTemplatePath = "$/Verwaltung/DS-Ordnervorlagen"
    
    # Pfad für die Vault Client Einstellungen (Backup und Wiederherstellen)
    $global:MuM_VaultClientSettings = "$/Verwaltung/Vault/Client Einstellungen"

    # Dateiname der Client Settings (muss z.B. bei Windows AD Anmeldung angepasst werden)
    $Date = Get-Date -Format d
    $global:MuM_VaultClientSettingsFileName = $vaultConnection.UserName + " " + $Date + ".zip"

    # Default Kategorie bei "Neuer Standard Ordner..."
    $global:MuM_defaultFolderCat = "Ordner"
    
    #Soll die Auswahl der Kategorien für neue Ordner gefiltert werden?
    #Die Filterfunktoon MuM_FilterFolderCategories muss entsprechend angepasst werden
    $global:MuM_FilterFolderCategories = $false
    
    #Wie ist der Anzeigename der Eigenschaft "Ersetzt durch"? Diese Variable wird für die Navigationsbefehle im Vault verwendet
    $global:MuM_ReplacedByPropName = "Ersetzt durch"
    
    #Wie ist der Anzeigename der Eigenschaft "Ersatz für"? Diese Variable wird für die Navigationsbefehle im Vault verwendet
    $global:MuM_ReplacementForPropName = "Ersatz für"
    
    #Wie ist der Anzeigename der Eigenschaft "Entstanden aus"? Diese Variable wird für die Navigationsbefehle im Vault verwendet
    $global:MuM_SourcePropName = "Entstanden aus"

    #Soll beim hinzufügen eines Jobs zur Warteschleife über das Data Standard Menü eine Windows Benachrichtigung angezeigt werden?
    #Diese Option wird erst nach einem Vault Client Neustart wirksam
    $global:AddJobsVerbose = $true

    #$dsDiag.Trace(">> Grundeinstellungen laden beendet")
}
#endregion

# Eigene Funktionen die für diese Umgebung benötigt werden
#region Custom Functions

#endregion

# Funktionen die Zusätzlich in Standardfunktionen ausgeführt werden
#region Additional Functions

#Wird ausgeführt wenn eine VDS Registerkarte geladen wird
Function Additional_InitializeTabWindow {

}

#Wird zum Beginn (vor allen Standardfunktionen) von InitializeWindow ausgeführt
Function Additional_InitializeWindow_Start {
    #$dsDiag.Clear()
    #$dsDiag.ShowLog()
}


#Wird zum Ende (nach allen Standardfunktionen) von InitializeWindow ausgeführt
Function Additional_InitializeWindow_End {    

}

#Wird bei jedem Selectionswechsel ausgeführt
Function Additional_OnTabContextChanged {

}

#Wird bei jedem Wechsel der Kategie ausgeführt (gilt für Neuer Ordner, Neue Datei und Neues Custom Object) 
Function Additional_MuM_OnCategoryChanged {
    
}

#Wird im Dialog "Neue Standard Datei" immer ausgeführt wenn eine neue Vorlage gewählt wurde
#Die gewählte Vorlage steht in folgenden globalen Variablen zur Verfügung
#$global:MuM_selectedTemplate, $global:MuM_selectedTemplateProps
Function Additional_MuM_OnTemplateChanged {

}

#Wird bei der Anmeldung im Vault Client ausgeführt
Function Additional_OnLogOn {

}

#Wird beim abmmelden im vault Client ausgeführt
Function Additional_OnLogOff {

}

#Wird ausgeführt wenn ein Dialogfeld mit OK beendet wird
Function Additional_MuM_OnPostCloseDialog {

}

#Filtert die angebotenen Kategorien für neue Ordner in der Kategorieauswahl anhand unterschiedlicher Kriterien
#$ValidCats  = welche Kategorien sollen angeboten werden?
#$InvalidCats = welche Kategorien sollen von der Liste ausgenommen werden?
#Mit der globalen Variabel $global:MuM_defaultFolderCatt kann, sofern mehrere Kategorien in der Liste angeboten werden, die Vorgabe festgelegt werden
Function MuM_FilterFolderCategories {
    param($Categories)
    
    #Kategorie des markierten Ordners
    $cat = $MuM_Folder.cat.CatName
        
    #Kategorien abhängig des selektierten  Ordners filtern
    switch($cat){
        "Konstruktion"{
            $InvalidCats = @("Administration","Konstruktion")
        }
        "Administration" {
            #Im Ordnervorlagen Ordner sollen alle Kategorien zur Verfügung stehen
            if($MuM_Folder.FullName -eq $global:MuM_FolderTemplatePath ){
                $InvalidCats = @("")
            }else{
                $ValidCats = @("Administration")
            }
        }
        default {
            $InvalidCats = @("Administration","Konstruktion")
        }
    }
    
    #Ausgabe filtern (diese Funktion nicht anpassen)
    $Categories = MuM_FilterObjects -Objects $Categories -ValidObjects $ValidCats -InvalidObjects $InvalidCats
    
    return $Categories
}

#Filtert die angebotenen Kategorien für neue CustomObjects  in der Kategorieauswahl anhand unterschiedlicher Kriterien
#$ValidCats  = welche Kategorien sollen angeboten werden?
#$InvalidCats = welche Kategorien sollen von der Liste ausgenommen werden?
#Mit der globalen Variabel $global:MuM_defaultCustomObjectCat kann, sofern mehrere Kategorien in der Liste angeboten werden, die Vorgabe festgelegt werden
Function MuM_FilterCustomObjectCategories {
    param($Categories)
    
    #$Prop["_CustomObjectDefName"].Value enthält den Namen des CustomObjekcs
    $CustomObjectCat = $Prop["_CustomObjectDefName"].Value

    switch($CustomObjectCat){
        "CustomObject"{
            $ValidCats = @("CustomObject")
        }
        default {
            $InvalidCats = @()
        }
    }
    
    #Ausgabe filtern (diese Funktion nicht anpassen)
    $Categories = MuM_FilterObjects -Objects $Categories -ValidObjects $ValidCats -InvalidObjects $InvalidCats
       
    return $Categories
}
#endregion

# Funktion: Anhänge exportieren
# folgende Funktion wird für jede exportierte Datei aufgerufen um den Dateinamen festzulegen
# $fileToExport ist ein powerVault File Objekt mit diversen besonderheiten ->
# $fileToExport.ParentFile bietet Zugriff auf das powerVault Objekt der übergeordneten Datei (kann zur Differenzierung verwendet werden)
function MuM_GetFileNameForExport {
    param($fileToExport)
    
    # Zugriff auf Vault Eigenschaften mittels %Eigenschaftsname%
    # %NameWithoutExtension% -> Dateiname ohne Dateierweiterung
    # %_Extension% -> Dateierweiterung

    if($fileToExport.ParentFile.Kategoriename -eq "3D-Konstruktion Zeichnung"){
        $downloadedAttName = "%NameWithoutExtension% - %Titel% - Rev.%Revision%.%_Extension%"
    }else{
        $downloadedAttName = "%NameWithoutExtension% - %Titel%.%_Extension%"
    }
    
    $ExportName = MuM_ObjectToFormattedString -Object $fileToExport -Template $downloadedAttName -ReplaceEmptyBy ""
    $ExportName = MuM_ConverTo-WindowsFileName -Text $ExportName

    return $ExportName
}