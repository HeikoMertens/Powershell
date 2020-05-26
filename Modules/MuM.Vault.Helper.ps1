<#
	Helperfunctions for Vault

	(c) Mensch und Maschine Deutschland GmbH
#>

<#
	Set the entity attributs to a vault file
#>
function Set-MuMVaultEntityAttribs {
	[outputtype([void])]
	Param (
		[Parameter(Mandatory)]
		[long] $entityId,
		[Parameter(Mandatory)]
		[string] $namespace,
		[Parameter(Mandatory)]
		[hashtable] $fields
	)

	foreach ($v in $fields.GetEnumerator()) {
		$vault.PropertyService.SetEntityAttribute($entityId, $namespace, $v.Name, $v.Value)
	}
}
