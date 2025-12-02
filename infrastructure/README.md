# TAURON TD Deep Search Infrastructure

Konfiguracja Bicep do wdrożenia infrastruktury TAURON TD Deep Search na platformie Azure.

## Wdrażane zasoby

- **Virtual Network** - Sieć wirtualna z dwoma podsieciami
- **Ubuntu Virtual Machine** - Maszyna wirtualna z systemem Ubuntu 22.04 LTS
- **AI Foundry (Azure AI Services)** - Usługi AI z dostępem tylko przez private endpoint
- **Bing Search** - Usługa wyszukiwania Bing do grounding AI
- **Key Vault** - Bezpieczne przechowywanie sekretów
- **Private DNS Zones** - W osobnej grupie zasobów dla izolacji sieciowej

## Architektura

```
┌─────────────────────────────────────────────────────────────────────────┐
│                    Główna Grupa Zasobów (rg-tauron-td-dev-westeurope)   │
│  ┌───────────────────────────────────────────────────────────────────┐  │
│  │                      Virtual Network (10.0.0.0/16)                 │  │
│  │                                                                    │  │
│  │  ┌─────────────────────┐    ┌─────────────────────────────────┐  │  │
│  │  │   Podsieć VM        │    │   Podsieć Private Endpoints     │  │  │
│  │  │   (10.0.1.0/24)     │    │   (10.0.2.0/24)                │  │  │
│  │  │                     │    │                                 │  │  │
│  │  │  ┌───────────────┐  │    │  ┌───────────┐ ┌───────────┐  │  │  │
│  │  │  │  Ubuntu VM    │  │    │  │ PE: AI    │ │ PE: Key   │  │  │  │
│  │  │  │               │  │    │  │ Foundry   │ │ Vault     │  │  │  │
│  │  │  └───────────────┘  │    │  └───────────┘ └───────────┘  │  │  │
│  │  └─────────────────────┘    └─────────────────────────────────┘  │  │
│  └───────────────────────────────────────────────────────────────────┘  │
│                                                                          │
│  ┌───────────────┐  ┌───────────────────┐  ┌──────────────────────────┐ │
│  │  AI Foundry   │  │   Bing Search     │  │      Key Vault           │ │
│  │  (private)    │  │   (global)        │  │      (private)           │ │
│  └───────────────┘  └───────────────────┘  └──────────────────────────┘ │
└─────────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────────┐
│                 Grupa Zasobów DNS (rg-tauron-td-dns-dev-westeurope)     │
│                                                                          │
│  ┌─────────────────────────┐  ┌─────────────────────────────────────┐   │
│  │ Private DNS Zone:       │  │ Private DNS Zone:                   │   │
│  │ cognitiveservices.azure │  │ vaultcore.azure.net                 │   │
│  └─────────────────────────┘  └─────────────────────────────────────┘   │
│                                                                          │
│  ┌─────────────────────────┐                                            │
│  │ Private DNS Zone:       │                                            │
│  │ openai.azure.com        │                                            │
│  └─────────────────────────┘                                            │
└─────────────────────────────────────────────────────────────────────────┘
```

## Wymagania wstępne

1. **Subskrypcja Azure** - Aktywna subskrypcja Azure
2. **Azure CLI** - Zainstalowane i skonfigurowane
3. **Bicep CLI** - Wersja 0.20.0 lub nowsza (instalowane z Azure CLI)
4. **Klucz SSH** - Do uwierzytelniania na maszynie wirtualnej

## Szybki start

### 1. Zaloguj się do Azure

```bash
az login
az account set --subscription "twoja-subskrypcja-id"
```

### 2. Skonfiguruj parametry

Skopiuj przykładowy plik parametrów i zaktualizuj wartości:

```bash
cp main.bicepparam.example.json main.parameters.json
```

Edytuj `main.parameters.json` i zaktualizuj:
- `vmSshPublicKey` - Twój publiczny klucz SSH
- `allowedSshSource` - Twój adres IP dla dostępu SSH (zalecane)
- Inne parametry według potrzeb

### 3. Zweryfikuj szablon

```bash
az deployment sub what-if \
  --location westeurope \
  --template-file main.bicep \
  --parameters @main.parameters.json
```

### 4. Wdróż infrastrukturę

```bash
az deployment sub create \
  --location westeurope \
  --template-file main.bicep \
  --parameters @main.parameters.json \
  --name tauron-td-deployment
```

## Struktura plików

```
infrastructure/
├── main.bicep                      # Główny szablon (subscription scope)
├── main.bicepparam.example.json    # Przykładowy plik parametrów
├── README.md                       # Ta dokumentacja
└── modules/
    ├── private-dns-zones.bicep     # Moduł Private DNS Zones
    ├── dns-vnet-links.bicep        # Moduł linków VNet do DNS
    └── main-infrastructure.bicep   # Moduł głównej infrastruktury
```

## Wdrażane zasoby

| Zasób | Opis | Grupa zasobów |
|-------|------|---------------|
| Resource Group (Main) | Główne zasoby | rg-tauron-td-{env}-{location} |
| Resource Group (DNS) | Private DNS Zones | rg-tauron-td-dns-{env}-{location} |
| Virtual Network | Sieć z dwoma podsieciami | Main RG |
| Ubuntu VM | Maszyna wirtualna Linux | Main RG |
| AI Foundry | Azure AI Services | Main RG |
| Bing Search | API wyszukiwania Bing | Main RG |
| Key Vault | Przechowywanie sekretów | Main RG |
| Private Endpoints | Dla AI Foundry i Key Vault | Main RG |
| Private DNS Zones | Rozwiązywanie DNS dla PE | DNS RG |

## Funkcje bezpieczeństwa

- **Private Endpoints** - AI Foundry i Key Vault dostępne tylko przez private endpoints
- **Network Security Groups** - Kontrola ruchu do podsieci VM
- **Key Vault** - Sekrety przechowywane bezpiecznie z autoryzacją RBAC
- **Managed Identities** - VM i usługi AI używają tożsamości zarządzanych

## Wyjścia (Outputs)

Po wdrożeniu dostępne są następujące wyjścia:

```bash
az deployment sub show \
  --name tauron-td-deployment \
  --query properties.outputs
```

Główne wyjścia:
- `vmPublicIp` - Publiczny adres IP dla dostępu SSH do VM
- `aiFoundryEndpoint` - Endpoint AI Foundry (dostępny przez private endpoint)
- `bingSearchEndpoint` - Endpoint Bing Search
- `keyVaultUri` - URI Key Vault

## Połączenie z VM

```bash
ssh azureuser@<vmPublicIp>
```

## Usunięcie zasobów

Usuń obie grupy zasobów:

```bash
az group delete --name rg-tauron-td-dev-westeurope --yes --no-wait
az group delete --name rg-tauron-td-dns-dev-westeurope --yes --no-wait
```

## Koszty

Następujące zasoby generują koszty:
- Virtual Machine (Standard_D2s_v3)
- AI Foundry (warstwa S0)
- Bing Search (warstwa S1)
- Key Vault (operacje)
- Public IP address

Sprawdź cennik Azure dla dokładnych szacunków.

## Rozwiązywanie problemów

### Rozwiązywanie DNS dla Private Endpoints

Jeśli masz problemy z rozwiązywaniem DNS:
1. Upewnij się, że Private DNS Zones są połączone z VNet
2. Sprawdź, czy VM może rozwiązać FQDN private endpoints
3. Zweryfikuj, że private endpoints są w odpowiedniej podsieci

### Łączność z VM

Jeśli nie możesz połączyć się z VM:
1. Sprawdź, czy Twój IP jest dozwolony w regule NSG
2. Upewnij się, że publiczny IP jest przypisany
3. Zweryfikuj poprawność klucza SSH
