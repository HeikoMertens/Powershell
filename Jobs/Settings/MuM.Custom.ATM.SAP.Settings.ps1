<#
	Settings for the Vault to SAP Connector for ATM

	(c) Mensch und Maschine Deutschland GmbH
#>

$connectionSap = @{
	User     = 'ATM2PDM';
	Password = 'ATM2PDM2014'
}

$serviceEndpoints = @{
	Item = 'http://sap-pe1.kmweg.wtlsh.de:8001/sap/bc/srt/rfc/sap/z_lo_atm_cre_chng_mat/100/z_lo_atm_cre_chng_mat/z_lo_atm_cre_chng_mat'
	Bom  = 'http://sap-pe1.kmweg.wtlsh.de:8001/sap/bc/srt/rfc/sap/z_lo_atm_cre_chng_stueli/100/z_lo_atm_cre_chng_stueli/z_lo_atm_cre_chng_stueli'
}

$entityAttribsItem = 'MuM.Custom.ATM.Item'

$entityAttribsBom = 'MuM.Custom.ATM.Bom'

