foreach ($selection in $vaultContext.CurrentSelectionSet) {
    MuM_CreateJobFromVaultSelection $selection "MuM.Custom.ATM.TransferBom.ps1"
}

MuM_ShowMessageBox -Message "Job für die Stücklistenüber erstellt"