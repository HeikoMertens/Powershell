function MuM_GetFileAssociationsByIds {
    param(
        [Parameter(Mandatory=$true)][Long[]]$fileIDs,
        [Autodesk.Connectivity.WebServices.FileAssocAlg]$associationAlgorithm = [Autodesk.Connectivity.WebServices.FileAssocAlg]::LatestTip,
        [Autodesk.Connectivity.WebServices.FileAssociationTypeEnum]$parentAssociationType = [Autodesk.Connectivity.WebServices.FileAssociationTypeEnum]::None,
        [switch]$parentRecurse,
        [Autodesk.Connectivity.WebServices.FileAssociationTypeEnum]$childAssociationType = [Autodesk.Connectivity.WebServices.FileAssociationTypeEnum]::All,
        [switch]$childRecurse,
        [switch]$includeRelatedDocuments,
        [switch]$includeLibraryFiles,
        [switch]$includeHidden
    )

    $fileAssociations = $vault.DocumentService.GetFileAssociationLitesByIds($fileIDs, $associationAlgorithm, $parentAssociationType, $parentRecurse, $childAssociationType, $childRecurse,$includeLibraryFiles, $includeRelatedDocuments, $includeHidden)

    return $fileAssociations
}

$file = $vaultContext.CurrentSelectionSet[0]
$file = $vault.DocumentService.GetLatestFileByMasterId($file.Id)
$validExtensions = @(".iam",".ipt",".idw",".dwg",".ipn")
$fileExt = [System.IO.Path]::GetExtension($file.Name)

if($validExtensions -contains $fileExt){
    #Benutzer Auswahl eines Ordners 
    $FolderBrowser = New-Object System.Windows.Forms.FolderBrowserDialog
    $result = $FolderBrowser.ShowDialog((New-Object System.Windows.Forms.Form -Property @{TopMost = $true }))

    if(Get-ChildItem -Path $FolderBrowser.SelectedPath){
        $qst = MuM_ShowMessageBox -message "Der gewählte Ordner ist nicht leer. Sollen die exportierten Dateien hinzugefügt werden?" -button YesNo -icon Question
        if($qst -eq "No"){
            return
        }
    }

    if ($result -eq [Windows.Forms.DialogResult]::OK){
        $SelectedPath = $FolderBrowser.SelectedPath
        if(!(Test-Path -Path $SelectedPath)){
            New-Item -ItemType Directory -Path $SelectedPath 
        }
        $logFile = $SelectedPath + "\" + $file.Name + "_ExportLog.txt"
        
        $date = Get-Date -Format "dd.MM.yyyy HH:mm"
        $text = "Export gestartet von {0} am {1} über {2}" -f $vaultConnection.UserName, $date , $file.Name
        $text | Out-File -FilePath $logFile -Append

        #Anhänge abhängig der selektierten Datei abrufen
        switch($fileExt){
            ".iam"{
                #Alle Anhänge der gesamten Struktur inkl. Anhänge (liefert nicht die Anhänge der Zeichnungen)
                $AllfilesAssociation = MuM_GetFileAssociationsByIds -fileIDs $file.Id -includeLibraryFiles -childRecurse -childAssociationType All -includeRelatedDocuments
                #Nur Anhänge aus der Gesamtliste filtern
                $filesAssociationAttachments = $AllfilesAssociation | Where-Object {$_.Typ -eq "Attachment"}
                #Zeichnungen aus der Gesamtliste filtern
                $filesAssociationDrawings = $vault.DocumentService.GetFilesByIds($AllfilesAssociation.ParFileId) | Where-Object {$_.FileClass -eq "DesignDocument"}
                #Anhänge der Zeichnungen ermitteln
                $filesAssociationDrawingsAttachments = MuM_GetFileAssociationsByIds -fileIDs $filesAssociationDrawings.Id -childAssociationType Attachment
                
                #Gesamtliste der runterzuladenen Dateien erstellen
                $filesToDownload = @()
                $filesToDownload += $filesAssociationAttachments
                $filesToDownload += $filesAssociationDrawingsAttachments
            }
            {($_ -eq ".ipt") -or ($_ -eq ".idw") -or ($_ -eq ".dwg") -or ($_ -eq ".ipn")}
            {
                #Alle Anhänge der gesamten Struktur inkl. Anhänge (liefert nicht die Anhänge der Zeichnungen)
                $AllfilesAssociation = MuM_GetFileAssociationsByIds -fileIDs $file.Id
                #Nur Anhänge aus der Gesamtliste filtern
                $filesAssociationAttachments = $AllfilesAssociation | Where-Object {$_.Typ -eq "Attachment"}

                #Gesamtliste der runterzuladenen Dateien erstellen
                $filesToDownload = @()
                $filesToDownload += $filesAssociationAttachments
            }
        }

        #Einträge mit ID -1 entfernen (Geisterreferenzen)
        $filesToDownload = $filesToDownload | Where-Object {$_.Id -ne "-1"}

        # Dateien nach MasterID / CldFileId gruppieren
        $filesToDownload = $filesToDownload | Group-Object CldFileId

        $filesToDownloadFull = @()

        foreach($fileToDownload in $filesToDownload){
            #Wenn gleiche Anhänge an unterschiedlichen Parents hängen, wird hier das erste Objekt ausgewählt
            $fileToDownload = $fileToDownload.Group[0]

            #powerVault File Objekt holen
            $fileToDownloadfull = Get-VaultFile -FileId $fileToDownload.cldFileID
            
            #Parent File Objekt hinzufügen
            $parentFile = Get-VaultFile -FileId $fileToDownload.ParFileId
            $fileToDownloadfull | Add-Member Noteproperty -Name "ParentFile" -Value $parentFile 
            
            $nameWithoutExtension = [System.Io.Path]::GetFileNameWithoutExtension($fileToDownloadfull.Name)
            $fileToDownloadfull | Add-Member Noteproperty -Name "NameWithoutExtension"-Value $nameWithoutExtension
            $filesToDownloadFull += $fileToDownloadfull
        }

        $ShowErrorLog = $false
        #Dateien mittels powervault runterladen
        foreach($fileToDownload in $filesToDownloadFull){
            
            #Runterladen der Datei
            $saveResult = Save-VaultFile -File $fileToDownload._FullPath -DownloadDirectory $SelectedPath
            try {
                $newName =  MuM_GetFileNameForExport -fileToExport $fileToDownload
            }catch{
                $text = "Abrufen von {0} als Anhang von {1} -> Fehler: Der neue Dateiname konnte nicht ermittelt werden.`r`n{2}`r`n{3}" -f $saveResult.Name, $fileToDownload.ParentFile.Name, $_.Exception, $_.ScriptStackTrace
                $text | Out-File -FilePath $logFile -Append
            }

            if($newName){
                $newNameAndPath = $SelectedPath + "\" + $newName
            
                #Prüfen ob bereits eine Datei mit diesem Namen abgerufen wurde (sofern z.B. kein eindeutiges Namensschema verwendet wurde)
                if(Test-Path -Path $newNameAndPath){
                    $text = "Abrufen von {0} als Anhang von {1} -> Fehler: Eine Datei mit dem Namen {2} exisitert bereits." -f $saveResult.Name, $fileToDownload.ParentFile.Name, $newName
                    $text | Out-File -FilePath $logFile -Append
                    Remove-Item -Path $saveResult.localPath -Force
                    $ShowErrorLog = $true
                }else{
                    $text = "Abrufen von {0} als Anhang von {1} -> Ok" -f $saveResult.Name, $fileToDownload.ParentFile.Name 
                    $text | Out-File -FilePath $logFile -Append
                    Rename-Item -Path $saveResult.localPath -NewName $newName -Force
                }
            }
        }

        #_V Ordner löschen
        $_V = $SelectedPath + "\_V\"
        Remove-Item -Path $_V -Force -Recurse
        
        MuM_ShowNotification -Title "Anhänge Exportieren" -Text "Abrufen von $($filesToDownloadFull.count) Dateien abgeschlossen" -ToolTipIcon Info

        # Zielordner im Explorer öffnen
        Start-Process $SelectedPath

        if($ShowErrorLog){
            Start-Process $logFile
        }
        
    }else {
        exit
    }
}else{
    MuM_showMessageBox -Message "Ein Export wird über diese Datei nicht unterstützt"
}