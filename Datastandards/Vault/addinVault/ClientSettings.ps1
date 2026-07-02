#Liest die verfügbaren Backups aus dem eingestellten Ordner aus
function MuM_GetBackups{
    
    #Pfad aus Custom.ps1 aufbereiten
    $Path = MuM_preparePath -path $global:MuM_VaultClientSettings
    
    $PreCheck = MuM_PreCheckForClientSettings
    if(!$PreCheck){
        return
    }

    $BackupFolder = $Vault.DocumentService.GetFolderByPath($Path)

    if($BackupFolder){
        $Backups= $Vault.DocumentService.GetLatestFilesByFolderId($BackupFolder.id,$false) | Where-Object {$_.Cloaked -eq $False}
    }
    
    if(!$Backups){
        $dsWindow.FindName("BTN_Restore").IsEnabled = $false
    }
  
    return @($Backups)
    
}

#Extrahiert ein .zip Archiv
function MuM_Expand-ZIPFile($file, $destination)
{
    $shell = new-object -com shell.application
    $zip = $shell.NameSpace($file)
    foreach($item in $zip.items())
    {
        $shell.Namespace($destination).copyhere($item)
    }
}

#Prüft ob alle Randbedinungen erfüllt sind
function MuM_PreCheckForClientSettings {
    
    #Pfad aus Custom.ps1 aufbereiten
    $Path = MuM_preparePath -path $global:MuM_VaultClientSettings
    
    $check = $true
    
    #Variable vorhanden?
    if(!$global:MuM_VaultClientSettings){
        MuM_ShowMessageBox -message "Die Variable 'MuM_VaultClientSettings' konnte in der Vault/Custom.ps1 nicht gefunden werden." -icon Error
        $check = $false
    }else{
    
        #Kann der Pfad im Vault ausgelsen werden?
        try {
            $BackupFolder = $Vault.DocumentService.GetFolderByPath($Path)
        }catch {
            MuM_ShowMessageBox -message "Der Ordner $Path konnte nicht gefunden werden." -icon Error
            $check = $false
        }
    }
    
    #Dialogfeld einrichten
    $dsWindow.FindName("BTN_Backup").IsEnabled = $check
    $dsWindow.FindName("BTN_Restore").IsEnabled = $check
  
    return $check    
}

function MuM_BackupSettings{       

    if($global:MuM_cOApps["powerVault"].loaded -eq $true){
    
        $VaultVersion = $VaultApplication.Title
        $VaultRelease= $VaultVersion.Substring($VaultVersion.Length -4)

        $GUID = [guid]::NewGuid()
        #Wo werden die Dateien temporör abgelegt?
        $tempFolder = $env:Temp + "\"+ $GUID + "\"

        #Speicherort der Backup Dateien im Vault
        $VaultFileLocation = MuM_preparePath -path $global:MuM_VaultClientSettings

        #Temp Zip Archiv
        $zipfile = $env:Temp +"\$GUID.zip"

        #Den gesamten VaultCommon Ordner kopieren
        #Hier werden unter anderem die gespeicherten Suchen und Verknüpfungen abgelegt
        $Source_VaultCommon = "$env:APPDATA\autodesk\VaultCommon"
        $Target_VaultCommon = $tempFolder + "VaultCommon"
        Copy-Item -Path $Source_VaultCommon -Destination $Target_VaultCommon -Recurse -Force

        #Den Gesamten Vault Ordner unter AppData kopieren
        $Source_AppData = $env:APPDATA + "\Autodesk\"+$VaultVersion
        $Target_AppData = $tempFolder + $VaultVersion
        Copy-Item -Path $Source_AppData -Destination $Target_AppData -Recurse -Force

        #Den gesamten CopyDesignRuleSets Ordner kopieren
        $Source_CopyDesignRuleSet_deu = $env:APPDATA + "\Autodesk\Copy Design-Regelsätze"
        $Source_CopyDesignRuleSet_eng = $env:APPDATA + "\Autodesk\Copy Design RuleSets"      
        #welche Sprache wird verwendet?
        if(Test-Path $Source_CopyDesignRuleSet_deu){
            $Source_CopyDesignRuleSet = $Source_CopyDesignRuleSet_deu
            $Target_CopyDesignRuleSet = $tempFolder + "Copy Design-Regelsätze"
        }else{
            $Source_CopyDesignRuleSet = $Source_CopyDesignRuleSet_eng
            $Target_CopyDesignRuleSet = $tempFolder + "Copy Design RuleSets"
        }
        Copy-Item -Path $Source_CopyDesignRuleSet -Destination $Target_CopyDesignRuleSet -Recurse -Force
        
        #Den Gesamten Autodesk Copy Design Ordner unter AppData kopieren
        $Source_CopyDesign = $env:APPDATA + "\Autodesk\Autodesk Copy Design "+$VaultRelease
        $Target_CopyDesign = $tempFolder + "\Autodesk Copy Design "+$VaultRelease
        Copy-Item -Path $Source_CopyDesign -Destination $Target_CopyDesign -Recurse -Force

        #XML Datei mit Infos zum Backup ablegen
        # Speichertort der Datei
        $XMLPath = $tempFolder + "ClientSettings.xml"
        MuM_WriteXMLInfoFile -XMLPath $XMLPath

        #Datei zippen
        Add-Type -Assembly "System.IO.Compression.FileSystem" ;
        [System.IO.Compression.ZipFile]::CreateFromDirectory("$tempFolder", "$zipfile");

        #Sonderzeichen im Dateinamen entfernen
        $MuM_VaultClientSettingsFileName = MuM_ConverTo-WindowsFileName -Text $global:MuM_VaultClientSettingsFileName
        $VaultFileLocation = $VaultFileLocation + $MuM_VaultClientSettingsFileName
        $AddZip = Add-VaultFile -From $zipfile -To $VaultFileLocation -Comment "$VaultVersion Client Einstellungen"
        
        $Tempzip = $env:Temp + "\" + $global:MuM_VaultClientSettingsFileName
        $remove= @($tempFolder,$zipfile,$Tempzip)
        MuM_ClientSettings_RemoveTemp -tempFolders $remove

        if($AddZip){
            MuM_ShowMessageBox -Message "Einstellungen erfolgreich unter $VaultFileLocation gesichert."
        }else{
            MuM_ShowMessageBox -Message "Fehler beim sichern der Einstellungen."
        }
    }else{
        MuM_ShowPowerVaultError
    }
}

#Lädt die Einstellungen aus dem Tresor runter und extrahiert diese.
#Anschließend wird eine Batch Datei ausgeführt und der Vault Client beendet
function MuM_RestoreBackup {
    param($BackupFile)

    if($global:MuM_cOApps["powerVault"].loaded -eq $true){     
        #temp Ordner mit GUID generieren
        $GUID = [guid]::NewGuid()
        $tempPath = $env:TMP + "\$GUID\" 
        
        #Wo liegt die Batch für die restore Routine?
        $BatchFile = "$env:ProgramData\Autodesk\Vault 2019\Extensions\DataStandard\Vault\addinVault\Menus\MuM_powerVault\ClientSettings.bat"
            
        #ClientSettings.zip aus Vault herunterladen          
        $Download_BackupFile = Get-VaultFile -FileId $BackupFile.Id -DownloadPath $tempPath

        if($Download_BackupFile){       
            #Client Settings entpacken
            MuM_Expand-ZIPFile -file $Download_BackupFile.LocalPath -destination $tempPath

            #Variablen an die Batch Datei übergeben
            $VaultVersion = $VaultApplication.Title
            $VaultRelease = $VaultVersion.Substring($VaultVersion.Length -4)
            $VaultServer = $vaultConnection.Server
                
            #Client Settings xml lesen (befindet sich in der Zip Datei und liefert Infos über das Backup)
            $XmlFile = $tempPath + "ClientSettings.xml"
            [xml]$ClientSettingsXML = get-content $XmlFile
                
            if($ClientSettingsXML){
                $BackVaultVersion = $ClientSettingsXML.VaultClientSettings.Application
                $BackupServerName = $ClientSettingsXML.VaultClientSettings.Servername
                
                if($BackVaultVersion -eq $VaultVersion){
                    if($BackupServerName -eq $VaultServer){
                        $result = MuM_ShowMessageBox -message "Ihr Vault Explorer wird nun eingerichtet.`nAlle aktuellen Einstellungen gehen verloren.`n`nDer Vault Explorer wird automatisch geschlossen und anschließend neu gestartet!" -button OKCancel
                        if($result -eq "Ok"){
                            #Externe Batch Datei ausführen -> Dateien kopieren etc.  
                            start-process -FilePath cmd.exe -ArgumentList "/C, `"$BatchFile`",`"$VaultVersion`", $VaultRelease, `"$tempPath`""                     
                            #Alle laufenden Vault Clients beenden
                            if($VaultVersion -like "Autodesk Vault Professional*"){
                                Get-Process "Connectivity.VaultPro" | Stop-Process
                            }elseif($VaultVersion -like "Autodesk Vault Workgroup*"){
                                Get-Process "Connectivity.VaultWkg" | Stop-Process
                            }
                        }else{
                            MuM_ClientSettings_RemoveTemp -tempFolders @($tempPath)
                            return
                        }
                    }else{
                        MuM_ShowMessageBox -message "Der Servername des Vault Backups '$BackupServerName' stimmt nicht mit Ihrem Servernamen '$VaultServer' überein.`nDas Backup ist nicht kompatibel." -icon Error
                        MuM_ClientSettings_RemoveTemp -tempFolders @($tempPath)
                        return
                    }
                }else{
                    MuM_ShowMessageBox -message "Die Vault Version des Backups '$BackVaultVersion' stimmt nicht mit Ihrer Vault Version '$VaultVersion' überein.`nDas Backup ist nicht kompatibel." -icon Error
                    MuM_ClientSettings_RemoveTemp -tempFolders @($tempPath)
                    return
                }
                    
            }else{
                MuM_ShowMessageBox -message "Konnte die Datei $XmlFile nicht finden -> Abbruch" -icon Error
                MuM_ClientSettings_RemoveTemp -tempFolders @($tempPath)
                return
            }
                          
        }else{
            MuM_ShowMessageBox -message "Konnte die Datei $BackupFile nicht finden" -icon Error
        }
    }else{
        MuM_ShowPowerVaultError
    }
}


function MuM_StartRestoreBackup{

    $SelectedBackup = $dsWindow.FindName("Backups").selectedItem
    MuM_RestoreBackup -BackupFile $SelectedBackup
}

function MuM_WriteXMLInfoFile {
    param($XMLPath)

    # XML erstellen
    $XmlWriter = New-Object System.XMl.XmlTextWriter($XMLPath,$Null)
 
    # XML formatieren
    $xmlWriter.Formatting = 'Indented'
    $xmlWriter.Indentation = 1
    $XmlWriter.IndentChar = "`t"
 
    # XML schreiben Starten
    $xmlWriter.WriteStartDocument()
    #$xmlWriter.WriteProcessingInstruction("xml-stylesheet", "type='text/xsl' href='style.xsl'")

    # Oberster Knoten  erstellen
    $xmlWriter.WriteStartElement('VaultClientSettings')

    $XmlWriter.WriteAttributeString("Application", "$($VaultApplication.Title)")
    $XmlWriter.WriteAttributeString("VaultVersion", "$($VaultApplication.Version)")
    $XmlWriter.WriteAttributeString("Servername", "$($vaultConnection.Server)")
    $XmlWriter.WriteAttributeString("UserID", "$($VaultConnection.UserID)")

    $xmlWriter.WriteEndElement() 

    # finalize the document:
    $xmlWriter.WriteEndDocument()
    $xmlWriter.Flush()
    $xmlWriter.Close()
}

#Löscht den Temporär erzeugten Ordner samt Inhalt
function MuM_ClientSettings_RemoveTemp {
    param($tempFolders)
    
    foreach($folder in $tempFolders){
        Remove-Item -Path $folder -Recurse -Force
    }  
}