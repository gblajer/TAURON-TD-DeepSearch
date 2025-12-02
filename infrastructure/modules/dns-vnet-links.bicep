// DNS VNet Links module
// Links Virtual Network to Private DNS Zones

@description('Virtual Network ID to link')
param vnetId string

@description('Name of the Cognitive Services DNS Zone')
param cognitiveServicesDnsZoneName string

@description('Name of the OpenAI DNS Zone')
param openaiDnsZoneName string

@description('Name of the Key Vault DNS Zone')
param keyVaultDnsZoneName string

@description('Tags for resources')
param tags object

// Reference existing DNS Zones
resource cognitiveServicesDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' existing = {
  name: cognitiveServicesDnsZoneName
}

resource openaiDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' existing = {
  name: openaiDnsZoneName
}

resource keyVaultDnsZone 'Microsoft.Network/privateDnsZones@2020-06-01' existing = {
  name: keyVaultDnsZoneName
}

// VNet Link for Cognitive Services DNS Zone
resource cognitiveServicesVnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: cognitiveServicesDnsZone
  name: 'link-cognitive-services'
  location: 'global'
  tags: tags
  properties: {
    virtualNetwork: {
      id: vnetId
    }
    registrationEnabled: false
  }
}

// VNet Link for OpenAI DNS Zone
resource openaiVnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: openaiDnsZone
  name: 'link-openai'
  location: 'global'
  tags: tags
  properties: {
    virtualNetwork: {
      id: vnetId
    }
    registrationEnabled: false
  }
}

// VNet Link for Key Vault DNS Zone
resource keyVaultVnetLink 'Microsoft.Network/privateDnsZones/virtualNetworkLinks@2020-06-01' = {
  parent: keyVaultDnsZone
  name: 'link-key-vault'
  location: 'global'
  tags: tags
  properties: {
    virtualNetwork: {
      id: vnetId
    }
    registrationEnabled: false
  }
}
