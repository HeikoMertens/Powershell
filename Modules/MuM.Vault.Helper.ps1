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

function Get-MuMVaultEntityAttribs {
	[OutputType([pscustomobject])]
	Param (
		[Parameter(Mandatory)]
		[long] $entityId,
		[Parameter(Mandatory)]
		[string] $namespace
	)

	$data = $vault.PropertyService.GetEntityAttributes($entityId, $namespace)
	$hash = @{ }
	foreach ($d in $data) {
		$hash[$d.Attr] = $d.Val
	}
	return [pscustomobject]$hash
}
