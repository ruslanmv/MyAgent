@maxLength(20)
@minLength(4)
@description('Used to generate names for all resources in this file')
param resourceBaseName string

@secure()
@description('Required in your bot project to access OpenAI service. You can get it from OpenAI > API > API Key')
param openaiKey string = ''

@secure()
@description('API key used to authenticate to OllaBridge (only needed when LLM_PROVIDER=ollabridge)')
param ollabridgeKey string = ''

@description('LLM provider selection: openai | ollabridge')
param llmProvider string = 'openai'

@description('OllaBridge base URL (e.g., https://ollabridge.example.com/v1 or http://localhost:11435/v1)')
param ollabridgeBaseUrl string = ''

@description('Ollama model name served through OllaBridge')
param ollabridgeModel string = 'llama3.1'

@secure()
@description('API key used to authenticate to MatrixLLM gateway (only needed when LLM_PROVIDER=matrixllm)')
param matrixllmKey string = ''

@description('Base URL for MatrixLLM gateway OpenAI-compatible API, including /v1 (e.g., https://matrixllm.yourdomain.com/v1)')
param matrixllmBaseUrl string = 'http://localhost:11436/v1'

@description('Model id to send to MatrixLLM (only needed when LLM_PROVIDER=matrixllm). Example: openai/gpt-4o-mini')
param matrixllmModel string = 'openai/gpt-4o-mini'

@secure()
@description('API key for generic OpenAI-compatible endpoint (only needed when LLM_PROVIDER=openai_compat)')
param openaiCompatKey string = ''

@description('Base URL for generic OpenAI-compatible API, including /v1')
param openaiCompatBaseUrl string = ''

@description('Model id for generic OpenAI-compatible endpoint')
param openaiCompatModel string = ''

param webAppSKU string
param linuxFxVersion string

@maxLength(42)
param botDisplayName string

param serverfarmsName string = resourceBaseName
param webAppName string = resourceBaseName
param identityName string = resourceBaseName
param location string = resourceGroup().location
param pythonVersion string = linuxFxVersion

resource identity 'Microsoft.ManagedIdentity/userAssignedIdentities@2023-01-31' = {
  location: location
  name: identityName
}

// Compute resources for your Web App
resource serverfarm 'Microsoft.Web/serverfarms@2021-02-01' = {
  kind: 'app,linux'
  location: location
  name: serverfarmsName
  sku: {
    name: webAppSKU
  }
  properties:{
    reserved: true
  }
}

// Web App that hosts your agent
resource webApp 'Microsoft.Web/sites@2021-02-01' = {
  kind: 'app,linux'
  location: location
  name: webAppName
  properties: {
    serverFarmId: serverfarm.id
    siteConfig: {
      alwaysOn: true
      appCommandLine: 'python app.py'
      linuxFxVersion: pythonVersion
      appSettings: [
        {
          name: 'WEBSITES_CONTAINER_START_TIME_LIMIT'
          value: '900'
        }
        {
          name: 'SCM_DO_BUILD_DURING_DEPLOYMENT'
          value: 'true'
        }
        {
          name: 'CLIENT_ID'
          value: identity.properties.clientId
        }
        {
          name: 'OPENAI_API_KEY'
          value: openaiKey
        }
        {
          name: 'OPENAI_MODEL_NAME'
          value: 'gpt-3.5-turbo'
        }
        {
          name: 'LLM_PROVIDER'
          value: llmProvider
        }
        {
          name: 'OLLBRIDGE_BASE_URL'
          value: ollabridgeBaseUrl
        }
        {
          name: 'OLLBRIDGE_MODEL'
          value: ollabridgeModel
        }
        {
          name: 'OLLBRIDGE_API_KEY'
          value: ollabridgeKey
        }
        {
          name: 'TENANT_ID'
          value: identity.properties.tenantId
        }
        { 
          name: 'BOT_TYPE'
          value: 'UserAssignedMsi' 
        }
      ]
      ftpsState: 'FtpsOnly'
    }
  }
  identity: {
    type: 'UserAssigned'
    userAssignedIdentities: {
      '${identity.id}': {}
    }
  }
}

// Register your web service as a bot with the Bot Framework
module azureBotRegistration './botRegistration/azurebot.bicep' = {
  name: 'Azure-Bot-registration'
  params: {
    resourceBaseName: resourceBaseName
    identityClientId: identity.properties.clientId
    identityResourceId: identity.id
    identityTenantId: identity.properties.tenantId
    botAppDomain: webApp.properties.defaultHostName
    botDisplayName: botDisplayName
  }
}

// The output will be persisted in .env.{envName}. Visit https://aka.ms/teamsfx-actions/arm-deploy for more details.
output BOT_AZURE_APP_SERVICE_RESOURCE_ID string = webApp.id
output BOT_DOMAIN string = webApp.properties.defaultHostName
output BOT_ID string = identity.properties.clientId
output BOT_TENANT_ID string = identity.properties.tenantId
