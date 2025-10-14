

'use client'

import { useState, useEffect } from 'react'
import { Save, Key, Brain, AlertCircle, CheckCircle2, Database } from 'lucide-react'
import { Button } from '@/components/ui/button'
import { Input } from '@/components/ui/input'
import { Label } from '@/components/ui/label'
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select'
import { Switch } from '@/components/ui/switch'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Alert, AlertDescription } from '@/components/ui/alert'
import { Badge } from '@/components/ui/badge'
import { Separator } from '@/components/ui/separator'
import { toast } from '@/hooks/use-toast'
import DashboardHeader from '@/components/dashboard-header'
import StorageSettings from '@/components/storage-settings'

interface GPT5Config {
  apiKey: string
  model: string
  verbosity: 'low' | 'medium' | 'high'
  reasoningEffort: 'minimal' | 'medium' | 'high'
  enableJsonSchema: boolean
  jsonSchemaEnabled: boolean
  enableFreeformFunctionCalling: boolean
  maxTokens: number
  temperature: number
  topP: number
}

const defaultConfig: GPT5Config = {
  apiKey: '',
  model: 'gpt-5',
  verbosity: 'medium',
  reasoningEffort: 'medium',
  enableJsonSchema: false,
  jsonSchemaEnabled: false,
  enableFreeformFunctionCalling: true,
  maxTokens: 4000,
  temperature: 0.7,
  topP: 1.0,
}

export default function SettingsPage() {
  const [config, setConfig] = useState<GPT5Config>(defaultConfig)
  const [loading, setLoading] = useState(true)
  const [saving, setSaving] = useState(false)
  const [testingConnection, setTestingConnection] = useState(false)
  const [connectionStatus, setConnectionStatus] = useState<'idle' | 'success' | 'error'>('idle')
  const [apiKeySource, setApiKeySource] = useState<'env' | 'db' | 'none'>('none')
  const [apiKeyMasked, setApiKeyMasked] = useState<string>('')
  const [modelSource, setModelSource] = useState<'env' | 'db'>('env')
  const [effectiveModel, setEffectiveModel] = useState<string>('gpt-5')

  useEffect(() => {
    loadConfig()
  }, [])

  const loadConfig = async () => {
    try {
      const response = await fetch('/api/config')
      if (response.ok) {
        const savedConfig = await response.json()
        setConfig({ ...defaultConfig, ...savedConfig })
        if (savedConfig.apiKeySource) setApiKeySource(savedConfig.apiKeySource)
        if (savedConfig.apiKeyMasked) setApiKeyMasked(savedConfig.apiKeyMasked)
        if (savedConfig.modelSource) setModelSource(savedConfig.modelSource)
        if (savedConfig.effectiveModel) setEffectiveModel(savedConfig.effectiveModel)
      }
    } catch (error) {
      console.error('Failed to load config:', error)
    } finally {
      setLoading(false)
    }
  }

  const saveConfig = async () => {
    setSaving(true)
    try {
      const response = await fetch('/api/config', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(config)
      })

      if (response.ok) {
        toast({
          title: "Settings saved",
          description: "Your GPT-5 configuration has been updated successfully.",
        })
      } else {
        throw new Error('Failed to save config')
      }
    } catch (error) {
      toast({
        title: "Error",
        description: "Failed to save settings. Please try again.",
        variant: "destructive",
      })
    } finally {
      setSaving(false)
    }
  }

  const testConnection = async () => {
    setTestingConnection(true)
    setConnectionStatus('idle')

    try {
      const response = await fetch('/api/test-connection', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ apiKey: config.apiKey || undefined, model: config.model })
      })

      if (response.ok) {
        setConnectionStatus('success')
        toast({
          title: "Connection successful",
          description: "Successfully connected to OpenAI GPT-5 API.",
        })
      } else {
        setConnectionStatus('error')
        const error = await response.json()
        toast({
          title: "Connection failed",
          description: error.message || "Failed to connect to OpenAI API.",
          variant: "destructive",
        })
      }
    } catch (error) {
      setConnectionStatus('error')
      toast({
        title: "Connection failed",
        description: "Network error. Please check your connection.",
        variant: "destructive",
      })
    } finally {
      setTestingConnection(false)
    }
  }

  if (loading) {
    return (
      <div className="min-h-screen">
        <DashboardHeader />
        <div className="flex items-center justify-center py-20">
          <div className="animate-pulse">Loading settings...</div>
        </div>
      </div>
    )
  }

  return (
    <div className="min-h-screen">
      <DashboardHeader />
      
      <div className="bg-gradient-to-br from-slate-50 to-blue-50 dark:from-slate-950 dark:to-blue-950 min-h-screen">
        <div className="max-w-4xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          {/* Header */}
          <div className="mb-8">
            <h1 className="text-3xl font-bold text-gray-900 dark:text-white mb-2">Settings</h1>
            <p className="text-gray-600 dark:text-gray-300">
              Configure your GPT-5 API settings for AI-powered SQL snippet analysis
            </p>
          </div>

          <Tabs defaultValue="storage" className="space-y-6">
            <TabsList className="grid w-full grid-cols-3">
              <TabsTrigger value="storage" className="flex items-center space-x-2">
                <Database className="h-4 w-4" />
                <span>Storage</span>
              </TabsTrigger>
              <TabsTrigger value="api" className="flex items-center space-x-2">
                <Key className="h-4 w-4" />
                <span>API Configuration</span>
              </TabsTrigger>
              <TabsTrigger value="ai" className="flex items-center space-x-2">
                <Brain className="h-4 w-4" />
                <span>AI Parameters</span>
              </TabsTrigger>
            </TabsList>

            <TabsContent value="storage" className="space-y-6">
              <StorageSettings />
            </TabsContent>

            <TabsContent value="api" className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle className="flex items-center space-x-2">
                    <Key className="h-5 w-5" />
                    <span>OpenAI API Configuration</span>
                  </CardTitle>
                  <CardDescription>
                    Configure your OpenAI API key and model selection for GPT-5
                  </CardDescription>
                </CardHeader>
                <CardContent className="space-y-6">
                  <div className="space-y-2">
                    <Label htmlFor="apiKey">API Key</Label>
                    <div className="flex space-x-2">
                      <Input
                        id="apiKey"
                        type="password"
                        placeholder="sk-..."
                        value={config.apiKey}
                        onChange={(e) => setConfig({ ...config, apiKey: e.target.value })}
                        className="flex-1"
                        disabled={apiKeySource === 'env'}
                      />
                      <Button 
                        onClick={testConnection} 
                        disabled={testingConnection}
                        variant="outline"
                      >
                        {testingConnection ? 'Testing...' : 'Test'}
                      </Button>
                    </div>
                    {apiKeySource === 'env' && (
                      <p className="text-xs text-gray-500 mt-1">Using environment key: <span className="font-mono">{apiKeyMasked || '********'}</span>. To use a different key for this app, enter it above and Save.</p>
                    )}
                    {connectionStatus === 'success' && (
                      <Alert className="bg-green-50 border-green-200 dark:bg-green-950 dark:border-green-800">
                        <CheckCircle2 className="h-4 w-4 text-green-600 dark:text-green-400" />
                        <AlertDescription className="text-green-800 dark:text-green-200">
                          API connection successful!
                        </AlertDescription>
                      </Alert>
                    )}
                    {connectionStatus === 'error' && (
                      <Alert variant="destructive">
                        <AlertCircle className="h-4 w-4" />
                        <AlertDescription>
                          Failed to connect to the API. Please check your key and try again.
                        </AlertDescription>
                      </Alert>
                    )}
                  </div>

                  <div className="space-y-2">
                    <Label htmlFor="model">GPT-5 Model Variant</Label>
                    <Select value={config.model} onValueChange={(value) => setConfig({ ...config, model: value })}>
                      <SelectTrigger>
                        <SelectValue />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="gpt-5">
                          <div className="flex items-center justify-between w-full">
                            <span>GPT-5</span>
                            <Badge variant="secondary">Recommended</Badge>
                          </div>
                        </SelectItem>
                        <SelectItem value="gpt-5-mini">
                          <div className="flex items-center justify-between w-full">
                            <span>GPT-5 Mini</span>
                            <Badge variant="secondary">Cost-optimized</Badge>
                          </div>
                        </SelectItem>
                        <SelectItem value="gpt-5-nano">
                          <div className="flex items-center justify-between w-full">
                            <span>GPT-5 Nano</span>
                            <Badge variant="secondary">High-throughput</Badge>
                          </div>
                        </SelectItem>
                      </SelectContent>
                    </Select>
                    <p className="text-sm text-gray-500 dark:text-gray-400">
                      Effective model: <span className="font-mono">{effectiveModel}</span> ({modelSource === 'env' ? 'from env' : 'from settings'})
                    </p>
                  </div>
                </CardContent>
              </Card>
            </TabsContent>

            <TabsContent value="ai" className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle className="flex items-center space-x-2">
                    <Brain className="h-5 w-5" />
                    <span>GPT-5 AI Parameters</span>
                  </CardTitle>
                  <CardDescription>
                    Fine-tune GPT-5's behavior for SQL snippet analysis
                  </CardDescription>
                </CardHeader>
                <CardContent className="space-y-6">
                  {/* GPT-5 Specific Parameters */}
                  <div className="space-y-4">
                    <h4 className="font-medium text-gray-900 dark:text-white">GPT-5 Exclusive Parameters</h4>
                    
                    <div className="space-y-2">
                      <Label htmlFor="verbosity">Verbosity</Label>
                      <Select value={config.verbosity} onValueChange={(value: 'low' | 'medium' | 'high') => setConfig({ ...config, verbosity: value })}>
                        <SelectTrigger>
                          <SelectValue />
                        </SelectTrigger>
                        <SelectContent>
                          <SelectItem value="low">
                            <div>
                              <div className="font-medium">Low</div>
                              <div className="text-sm text-gray-500">Terse, minimal prose</div>
                            </div>
                          </SelectItem>
                          <SelectItem value="medium">
                            <div>
                              <div className="font-medium">Medium</div>
                              <div className="text-sm text-gray-500">Balanced responses (default)</div>
                            </div>
                          </SelectItem>
                          <SelectItem value="high">
                            <div>
                              <div className="font-medium">High</div>
                              <div className="text-sm text-gray-500">Verbose, detailed explanations</div>
                            </div>
                          </SelectItem>
                        </SelectContent>
                      </Select>
                    </div>

                    <div className="space-y-2">
                      <Label htmlFor="reasoningEffort">Reasoning Effort</Label>
                      <Select value={config.reasoningEffort} onValueChange={(value: 'minimal' | 'medium' | 'high') => setConfig({ ...config, reasoningEffort: value })}>
                        <SelectTrigger>
                          <SelectValue />
                        </SelectTrigger>
                        <SelectContent>
                          <SelectItem value="minimal">
                            <div>
                              <div className="font-medium">Minimal</div>
                              <div className="text-sm text-gray-500">Fastest time-to-first-token</div>
                            </div>
                          </SelectItem>
                          <SelectItem value="medium">
                            <div>
                              <div className="font-medium">Medium</div>
                              <div className="text-sm text-gray-500">Standard reasoning depth</div>
                            </div>
                          </SelectItem>
                          <SelectItem value="high">
                            <div>
                              <div className="font-medium">High</div>
                              <div className="text-sm text-gray-500">Deep reasoning and analysis</div>
                            </div>
                          </SelectItem>
                        </SelectContent>
                      </Select>
                      <p className="text-xs text-muted-foreground mt-1">Reasoning effort is sent as <code>reasoning_effort</code> for chat/completions, and as <code>reasoning.effort</code> for the responses API.</p>
                    </div>

                    <Separator />

                    <div className="flex items-center justify-between">
                      <div className="space-y-1">
                        <Label htmlFor="jsonSchema">JSON Schema Response Format</Label>
                        <p className="text-sm text-gray-500 dark:text-gray-400">
                          Enable structured responses with type-safe JSON schema validation
                        </p>
                      </div>
                      <Switch
                        id="jsonSchema"
                        checked={config.enableJsonSchema}
                        onCheckedChange={(checked) => setConfig({ ...config, enableJsonSchema: checked })}
                      />
                    </div>

                    <div className="flex items-center justify-between">
                      <div className="space-y-1">
                        <Label htmlFor="freeformFunction">Freeform Function Calling</Label>
                        <p className="text-sm text-gray-500 dark:text-gray-400">
                          Allow direct text passing to external tools (SQL databases, shell scripts)
                        </p>
                      </div>
                      <Switch
                        id="freeformFunction"
                        checked={config.enableFreeformFunctionCalling}
                        onCheckedChange={(checked) => setConfig({ ...config, enableFreeformFunctionCalling: checked })}
                      />
                    </div>
                  </div>

                  <Separator />

                  {/* Standard Parameters */}
                  <div className="space-y-4">
                    <h4 className="font-medium text-gray-900 dark:text-white">Standard Parameters</h4>
                    
                    <div className="grid grid-cols-1 md:grid-cols-2 gap-4">
                      <div className="space-y-2">
                        <Label htmlFor="maxTokens">Max Tokens</Label>
                        <Input
                          id="maxTokens"
                          type="number"
                          min="1"
                          max="8000"
                          value={config.maxTokens}
                          onChange={(e) => setConfig({ ...config, maxTokens: parseInt(e.target.value) || 4000 })}
                        />
                      </div>

                      <div className="space-y-2">
                        <Label htmlFor="temperature">Temperature</Label>
                        <Input
                          id="temperature"
                          type="number"
                          min="0"
                          max="2"
                          step="0.1"
                          value={config.temperature}
                          onChange={(e) => setConfig({ ...config, temperature: parseFloat(e.target.value) || 0.7 })}
                        />
                      </div>
                    </div>

                    <div className="space-y-2">
                      <Label htmlFor="topP">Top P</Label>
                      <Input
                        id="topP"
                        type="number"
                        min="0"
                        max="1"
                        step="0.1"
                        value={config.topP}
                        onChange={(e) => setConfig({ ...config, topP: parseFloat(e.target.value) || 1.0 })}
                      />
                    </div>
                  </div>
                </CardContent>
              </Card>
            </TabsContent>
          </Tabs>

          {/* Save Button */}
          <div className="flex justify-end pt-6">
            <Button onClick={saveConfig} disabled={saving} size="lg">
              <Save className="h-4 w-4 mr-2" />
              {saving ? 'Saving...' : 'Save Settings'}
            </Button>
          </div>
        </div>
      </div>
    </div>
  )
}
