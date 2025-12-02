// Main Infrastructure module
// Deploys VNet, VM, AI Foundry, Bing Search, Key Vault and Private Endpoints

@description('Name of the project')
param projectName string

@description('Environment name')
param environment string

@description('Azure region')
param location string

@description('Unique suffix for resource names')
param uniqueSuffix string

@description('Tags for resources')
param tags object

@description('Address space for VNet')
param vnetAddressSpace string

@description('Address prefix for VM subnet')
param vmSubnetAddressPrefix string

@description('Address prefix for Private Endpoints subnet')
param privateEndpointSubnetAddressPrefix string

@description('VM size')
param vmSize string

@description('VM admin username')
param vmAdminUsername string

@description('VM SSH public key')
@secure()
param vmSshPublicKey string

@description('VM OS disk size in GB')
param vmOsDiskSizeGB int

@description('Allowed SSH source')
param allowedSshSource string

@description('AI Foundry SKU')
param aiFoundrySku string

@description('Bing Search SKU')
param bingSearchSku string

@description('Cognitive Services DNS Zone ID')
param cognitiveServicesDnsZoneId string

@description('Key Vault DNS Zone ID')
param keyVaultDnsZoneId string

// ============================================================================
// Virtual Network
// ============================================================================

resource vnet 'Microsoft.Network/virtualNetworks@2023-09-01' = {
  name: 'vnet-${projectName}-${environment}'
  location: location
  tags: tags
  properties: {
    addressSpace: {
      addressPrefixes: [vnetAddressSpace]
    }
    subnets: [
      {
        name: 'snet-vm'
        properties: {
          addressPrefix: vmSubnetAddressPrefix
          networkSecurityGroup: {
            id: nsgVm.id
          }
        }
      }
      {
        name: 'snet-private-endpoints'
        properties: {
          addressPrefix: privateEndpointSubnetAddressPrefix
        }
      }
    ]
  }
}

// Network Security Group for VM subnet
resource nsgVm 'Microsoft.Network/networkSecurityGroups@2023-09-01' = {
  name: 'nsg-vm-${projectName}-${environment}'
  location: location
  tags: tags
  properties: {
    securityRules: [
      {
        name: 'AllowSSH'
        properties: {
          priority: 1000
          direction: 'Inbound'
          access: 'Allow'
          protocol: 'Tcp'
          sourcePortRange: '*'
          destinationPortRange: '22'
          sourceAddressPrefix: allowedSshSource
          destinationAddressPrefix: '*'
        }
      }
    ]
  }
}

// ============================================================================
// Ubuntu Virtual Machine
// ============================================================================

// Public IP for VM
resource publicIpVm 'Microsoft.Network/publicIPAddresses@2023-09-01' = {
  name: 'pip-vm-${projectName}-${environment}'
  location: location
  tags: tags
  sku: {
    name: 'Standard'
  }
  properties: {
    publicIPAllocationMethod: 'Static'
  }
}

// Network Interface for VM
resource nicVm 'Microsoft.Network/networkInterfaces@2023-09-01' = {
  name: 'nic-vm-${projectName}-${environment}'
  location: location
  tags: tags
  properties: {
    ipConfigurations: [
      {
        name: 'ipconfig1'
        properties: {
          subnet: {
            id: vnet.properties.subnets[0].id
          }
          privateIPAllocationMethod: 'Dynamic'
          publicIPAddress: {
            id: publicIpVm.id
          }
        }
      }
    ]
  }
}

// Ubuntu Virtual Machine
resource vm 'Microsoft.Compute/virtualMachines@2023-09-01' = {
  name: 'vm-${projectName}-${environment}'
  location: location
  tags: tags
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    hardwareProfile: {
      vmSize: vmSize
    }
    osProfile: {
      computerName: 'vm-${projectName}'
      adminUsername: vmAdminUsername
      linuxConfiguration: {
        disablePasswordAuthentication: true
        ssh: {
          publicKeys: [
            {
              path: '/home/${vmAdminUsername}/.ssh/authorized_keys'
              keyData: vmSshPublicKey
            }
          ]
        }
      }
    }
    storageProfile: {
      imageReference: {
        publisher: 'Canonical'
        offer: '0001-com-ubuntu-server-jammy'
        sku: '22_04-lts-gen2'
        version: 'latest'
      }
      osDisk: {
        createOption: 'FromImage'
        managedDisk: {
          storageAccountType: 'Premium_LRS'
        }
        diskSizeGB: vmOsDiskSizeGB
      }
    }
    networkProfile: {
      networkInterfaces: [
        {
          id: nicVm.id
        }
      ]
    }
  }
}

// ============================================================================
// AI Foundry (Azure AI Services / Cognitive Services)
// ============================================================================

resource aiFoundry 'Microsoft.CognitiveServices/accounts@2023-10-01-preview' = {
  name: 'cog-${projectName}-${uniqueSuffix}'
  location: location
  tags: tags
  kind: 'CognitiveServices'
  sku: {
    name: aiFoundrySku
  }
  identity: {
    type: 'SystemAssigned'
  }
  properties: {
    customSubDomainName: 'cog-${projectName}-${uniqueSuffix}'
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      defaultAction: 'Deny'
    }
  }
}

// Private Endpoint for AI Foundry
resource privateEndpointAiFoundry 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: 'pe-ai-foundry-${projectName}-${environment}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: vnet.properties.subnets[1].id
    }
    privateLinkServiceConnections: [
      {
        name: 'psc-ai-foundry'
        properties: {
          privateLinkServiceId: aiFoundry.id
          groupIds: ['account']
        }
      }
    ]
  }
}

// Private DNS Zone Group for AI Foundry
resource privateEndpointAiFoundryDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-09-01' = {
  parent: privateEndpointAiFoundry
  name: 'ai-foundry-dns-zone-group'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'cognitive-services-dns'
        properties: {
          privateDnsZoneId: cognitiveServicesDnsZoneId
        }
      }
    ]
  }
}

// ============================================================================
// Bing Search Resource for Grounding
// ============================================================================

resource bingSearch 'Microsoft.Bing/accounts@2020-06-10' = {
  name: 'bing-${projectName}-${uniqueSuffix}'
  location: 'global'
  tags: tags
  sku: {
    name: bingSearchSku
  }
  kind: 'Bing.Search.v7'
}

// ============================================================================
// Key Vault
// ============================================================================

resource keyVault 'Microsoft.KeyVault/vaults@2023-07-01' = {
  name: 'kv-${projectName}-${uniqueSuffix}'
  location: location
  tags: tags
  properties: {
    tenantId: subscription().tenantId
    sku: {
      family: 'A'
      name: 'standard'
    }
    enableRbacAuthorization: true
    enableSoftDelete: true
    softDeleteRetentionInDays: 7
    enablePurgeProtection: false
    publicNetworkAccess: 'Disabled'
    networkAcls: {
      defaultAction: 'Deny'
      bypass: 'AzureServices'
    }
  }
}

// Private Endpoint for Key Vault
resource privateEndpointKeyVault 'Microsoft.Network/privateEndpoints@2023-09-01' = {
  name: 'pe-kv-${projectName}-${environment}'
  location: location
  tags: tags
  properties: {
    subnet: {
      id: vnet.properties.subnets[1].id
    }
    privateLinkServiceConnections: [
      {
        name: 'psc-key-vault'
        properties: {
          privateLinkServiceId: keyVault.id
          groupIds: ['vault']
        }
      }
    ]
  }
}

// Private DNS Zone Group for Key Vault
resource privateEndpointKeyVaultDnsGroup 'Microsoft.Network/privateEndpoints/privateDnsZoneGroups@2023-09-01' = {
  parent: privateEndpointKeyVault
  name: 'key-vault-dns-zone-group'
  properties: {
    privateDnsZoneConfigs: [
      {
        name: 'key-vault-dns'
        properties: {
          privateDnsZoneId: keyVaultDnsZoneId
        }
      }
    ]
  }
}

// ============================================================================
// Outputs
// ============================================================================

output vnetName string = vnet.name
output vnetId string = vnet.id
output vmSubnetId string = vnet.properties.subnets[0].id
output privateEndpointSubnetId string = vnet.properties.subnets[1].id

output vmName string = vm.name
output vmPublicIp string = publicIpVm.properties.ipAddress
output vmPrivateIp string = nicVm.properties.ipConfigurations[0].properties.privateIPAddress
output vmIdentityPrincipalId string = vm.identity.principalId

output aiFoundryName string = aiFoundry.name
output aiFoundryId string = aiFoundry.id
output aiFoundryEndpoint string = aiFoundry.properties.endpoint

output bingSearchName string = bingSearch.name
output bingSearchId string = bingSearch.id
output bingSearchEndpoint string = 'https://api.bing.microsoft.com/'

output keyVaultName string = keyVault.name
output keyVaultId string = keyVault.id
output keyVaultUri string = keyVault.properties.vaultUri
