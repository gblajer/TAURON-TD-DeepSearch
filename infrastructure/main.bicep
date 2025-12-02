// Main Bicep template for TAURON TD Deep Search infrastructure
// Deploys: Virtual Network, Ubuntu VM, AI Foundry with private endpoint, Bing Search, Private DNS Zones

targetScope = 'subscription'

@description('Name of the project')
param projectName string = 'tauron-td'

@description('Environment name')
@allowed(['dev', 'staging', 'prod'])
param environment string = 'dev'

@description('Azure region for resource deployment')
param location string = 'westeurope'

@description('Address space for the Virtual Network')
param vnetAddressSpace string = '10.0.0.0/16'

@description('Address prefix for the VM subnet')
param vmSubnetAddressPrefix string = '10.0.1.0/24'

@description('Address prefix for the Private Endpoints subnet')
param privateEndpointSubnetAddressPrefix string = '10.0.2.0/24'

@description('Size of the Virtual Machine')
param vmSize string = 'Standard_D2s_v3'

@description('Admin username for the Virtual Machine')
param vmAdminUsername string = 'azureuser'

@description('SSH public key for VM authentication')
@secure()
param vmSshPublicKey string

@description('Size of the OS disk in GB')
param vmOsDiskSizeGB int = 128

@description('Source IP address/range allowed for SSH access')
param allowedSshSource string = '*'

@description('SKU for Azure AI Services (AI Foundry)')
param aiFoundrySku string = 'S0'

@description('SKU for Bing Search')
param bingSearchSku string = 'S1'

// Generate unique suffix for resource names
var uniqueSuffix = uniqueString(subscription().subscriptionId, projectName, environment)
var tags = {
  Environment: environment
  Project: 'TAURON-TD-DeepSearch'
  ManagedBy: 'Bicep'
}

// Resource Group names
var mainResourceGroupName = 'rg-${projectName}-${environment}-${location}'
var dnsResourceGroupName = 'rg-${projectName}-dns-${environment}-${location}'

// Main Resource Group
resource mainResourceGroup 'Microsoft.Resources/resourceGroups@2023-07-01' = {
  name: mainResourceGroupName
  location: location
  tags: tags
}

// DNS Resource Group (separate for Private DNS Zones)
resource dnsResourceGroup 'Microsoft.Resources/resourceGroups@2023-07-01' = {
  name: dnsResourceGroupName
  location: location
  tags: tags
}

// Deploy Private DNS Zones in separate resource group
module privateDnsZones 'modules/private-dns-zones.bicep' = {
  scope: dnsResourceGroup
  name: 'privateDnsZones'
  params: {
    tags: tags
  }
}

// Deploy main infrastructure
module mainInfrastructure 'modules/main-infrastructure.bicep' = {
  scope: mainResourceGroup
  name: 'mainInfrastructure'
  params: {
    projectName: projectName
    environment: environment
    location: location
    uniqueSuffix: uniqueSuffix
    tags: tags
    vnetAddressSpace: vnetAddressSpace
    vmSubnetAddressPrefix: vmSubnetAddressPrefix
    privateEndpointSubnetAddressPrefix: privateEndpointSubnetAddressPrefix
    vmSize: vmSize
    vmAdminUsername: vmAdminUsername
    vmSshPublicKey: vmSshPublicKey
    vmOsDiskSizeGB: vmOsDiskSizeGB
    allowedSshSource: allowedSshSource
    aiFoundrySku: aiFoundrySku
    bingSearchSku: bingSearchSku
    cognitiveServicesDnsZoneId: privateDnsZones.outputs.cognitiveServicesDnsZoneId
    keyVaultDnsZoneId: privateDnsZones.outputs.keyVaultDnsZoneId
  }
}

// Link VNet to DNS Zones
module dnsVnetLinks 'modules/dns-vnet-links.bicep' = {
  scope: dnsResourceGroup
  name: 'dnsVnetLinks'
  params: {
    vnetId: mainInfrastructure.outputs.vnetId
    cognitiveServicesDnsZoneName: privateDnsZones.outputs.cognitiveServicesDnsZoneName
    openaiDnsZoneName: privateDnsZones.outputs.openaiDnsZoneName
    keyVaultDnsZoneName: privateDnsZones.outputs.keyVaultDnsZoneName
    tags: tags
  }
}

// Outputs
output mainResourceGroupName string = mainResourceGroup.name
output dnsResourceGroupName string = dnsResourceGroup.name
output vnetName string = mainInfrastructure.outputs.vnetName
output vnetId string = mainInfrastructure.outputs.vnetId
output vmName string = mainInfrastructure.outputs.vmName
output vmPublicIp string = mainInfrastructure.outputs.vmPublicIp
output vmPrivateIp string = mainInfrastructure.outputs.vmPrivateIp
output aiFoundryName string = mainInfrastructure.outputs.aiFoundryName
output aiFoundryEndpoint string = mainInfrastructure.outputs.aiFoundryEndpoint
output bingSearchName string = mainInfrastructure.outputs.bingSearchName
output bingSearchEndpoint string = mainInfrastructure.outputs.bingSearchEndpoint
output keyVaultName string = mainInfrastructure.outputs.keyVaultName
output keyVaultUri string = mainInfrastructure.outputs.keyVaultUri
