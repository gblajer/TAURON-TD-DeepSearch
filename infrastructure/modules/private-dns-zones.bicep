// Private DNS Zones module
// Creates Private DNS Zones in a separate resource group

@description('Tags for resources')
param tags object

// Private DNS Zone for Cognitive Services
resource cognitiveServicesDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.cognitiveservices.azure.com'
  location: 'global'
  tags: tags
}

// Private DNS Zone for OpenAI
resource openaiDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.openai.azure.com'
  location: 'global'
  tags: tags
}

// Private DNS Zone for Key Vault
resource keyVaultDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' = {
  name: 'privatelink.vaultcore.azure.net'
  location: 'global'
  tags: tags
}

// Outputs
output cognitiveServicesDnsZoneId string = cognitiveServicesDnsZone.id
output cognitiveServicesDnsZoneName string = cognitiveServicesDnsZone.name
output openaiDnsZoneId string = openaiDnsZone.id
output openaiDnsZoneName string = openaiDnsZone.name
output keyVaultDnsZoneId string = keyVaultDnsZone.id
output keyVaultDnsZoneName string = keyVaultDnsZone.name
