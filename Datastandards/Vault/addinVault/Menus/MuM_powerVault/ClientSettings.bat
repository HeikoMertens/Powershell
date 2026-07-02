@echo off
REM Zeichensatz auf Windows 1252 festlegen & Umlaute als Variable bereitstellen
chcp 1252>nul
set ue=ü
set ae=ä
set oe=ö
set Uue=Ü
set Aae=Ä
set Ooe=Ö
set ss=ß
chcp 850>nul


REM Einstellungen
REM ----------------------------------------
set VaultVersion=%~1
set VaultRelease=%~2
set BackupFilePath=%~3
set VaultTyp=%VaultVersion:~0,-5%
set LogFile="%TEMP%\VaultClientEinstellungen.txt"
REM ----------------------------------------

echo -------------------------------------
echo Vault Client einrichten f%ue%r %VaultVersion%
echo (c)Mensch und Maschine At Work GmbH
echo Backup: %BackupFilePath%
echo -------------------------------------

REM Prüfen ob der Vault Explorer läuft
:CheckVaultInstanz
if "%VaultTyp%" == "Autodesk Vault Workgroup" (
	set Programm=Connectivity.VaultWkg.exe
) else (
	set Programm=Connectivity.VaultPro.exe
)

tasklist |find /i "%Programm%" >nul 
if %errorlevel% == 0 ( 
	echo Bitte beenden Sie den Vault Explorer

	timeout /T 1 /nobreak
	goTo CheckVaultInstanz
) else ( 
	goTo Process 
)


:Process
REM Verarbeitung ->Daten kopieren (/a-:r = Schreibschutz entfernen) (/mir = Ordner komplett spiegeln)

REM Copy Design Settings
set Source_CopyDesign="%BackupFilePath%\Autodesk Copy Design %VaultRelease%"
set Target_CopyDesign="%appdata%\Autodesk\Autodesk Copy Design %VaultRelease%"
ROBOCOPY %Source_CopyDesign% %Target_CopyDesign% /a-:r /mir >>%LogFile%

REM Copy Design Rule Sets Settings (deutsch)
set Source_CopyDesignRuleSets="%BackupFilePath%\Copy Design-Regels%ae%tze"
set Target_CopyDesignRuleSets="%appdata%\Autodesk\Copy Design-Regels%ae%tze"
ROBOCOPY %Source_CopyDesignRuleSets% %Target_CopyDesignRuleSets% /a-:r /mir >>%LogFile%

REM Copy Design Rule Sets Settings (englisch)
set Source_CopyDesignRuleSets="%BackupFilePath%\Copy Design Rule Sets"
set Target_CopyDesignRuleSets="%appdata%\Autodesk\Copy Design Rule Sets"
ROBOCOPY %Source_CopyDesignRuleSets% %Target_CopyDesignRuleSets% /a-:r /mir >>%LogFile%

REM Autodesk Vault Workgroup/Professional Client Settings
set Source_VaultProf="%BackupFilePath%\%VaultVersion%"
set Target_VaultProf="%appdata%\Autodesk\%VaultVersion%"
ROBOCOPY %Source_VaultProf% %Target_VaultProf% /a-:r /mir >>%LogFile%

REM Autodesk Vault
set Source_VaultCommon="%BackupFilePath%\VaultCommon"
set Target_VaultCommon="%appdata%\Autodesk\VaultCommon"
ROBOCOPY %Source_VaultCommon% %Target_VaultCommon% /a-:r /mir >>%LogFile%

REM Temp Ordner löschen
rmdir /s /q %BackupFilePath%

REM Vault Explorer starten
set VaultExe=%VaultVersion:~9%
if "%VaultTyp%" == "Autodesk Vault Workgroup" (
	"C:\Program Files\Autodesk\%VaultExe%\Explorer\Connectivity.VaultWkg.exe"
) else (
	"C:\Program Files\Autodesk\%VaultExe%\Explorer\Connectivity.VaultPro.exe"
)

exit