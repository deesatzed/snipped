


'use client'

import { useState, useEffect } from 'react'
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from '@/components/ui/card'
import { Button } from '@/components/ui/button'
import { Tabs, TabsContent, TabsList, TabsTrigger } from '@/components/ui/tabs'
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from '@/components/ui/select'
import { Input } from '@/components/ui/input'
import { Textarea } from '@/components/ui/textarea'
import { 
  BarChart3, 
  TrendingUp, 
  Database, 
  Clock, 
  Users, 
  FileText,
  Zap,
  Search
} from 'lucide-react'
import DashboardHeader from '@/components/dashboard-header'
import PerformanceAnalyzer from '@/components/performance-analyzer'

export default function AnalyticsPage() {
  const [selectedSnippet, setSelectedSnippet] = useState('')
  const [customSQL, setCustomSQL] = useState('')
  const [activeTab, setActiveTab] = useState('overview')

  // Mock data for analytics
  const overviewStats = {
    totalSnippets: 156,
    totalAnalyzes: 89,
    avgPerformanceScore: 87.3,
    topIssues: ['SELECT *', 'Missing WHERE clauses', 'Unoptimized JOINs']
  }

  const recentAnalyzes = [
    {
      id: '1',
      name: 'User Management Query',
      performanceScore: 92,
      complexity: 'Medium',
      analyzed: '2 hours ago'
    },
    {
      id: '2',
      name: 'Sales Report Procedure',
      performanceScore: 78,
      complexity: 'High',
      analyzed: '5 hours ago'
    },
    {
      id: '3',
      name: 'Inventory Update Script',
      performanceScore: 95,
      complexity: 'Low',
      analyzed: '1 day ago'
    }
  ]

  return (
    <div className="min-h-screen">
      <DashboardHeader title="Analytics" description="SQL query performance insights" />
      
      <div className="bg-gradient-to-br from-blue-50 via-white to-purple-50 dark:from-gray-900 dark:via-gray-800 dark:to-gray-900 min-h-screen">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
          {/* Header */}
          <div className="mb-8">
            <h1 className="text-3xl font-bold text-gray-900 dark:text-white mb-2">
              SQL Performance Analytics
            </h1>
            <p className="text-gray-600 dark:text-gray-300">
              Analyze, optimize, and monitor your SQL code performance with AI-powered insights.
            </p>
          </div>

          <Tabs value={activeTab} onValueChange={setActiveTab} className="space-y-6">
            <TabsList className="grid grid-cols-4 w-full">
              <TabsTrigger value="overview" className="flex items-center gap-2">
                <BarChart3 className="h-4 w-4" />
                Overview
              </TabsTrigger>
              <TabsTrigger value="analyzer" className="flex items-center gap-2">
                <Zap className="h-4 w-4" />
                SQL Analyzer
              </TabsTrigger>
              <TabsTrigger value="custom" className="flex items-center gap-2">
                <FileText className="h-4 w-4" />
                Custom Analysis
              </TabsTrigger>
              <TabsTrigger value="history" className="flex items-center gap-2">
                <Clock className="h-4 w-4" />
                Analysis History
              </TabsTrigger>
            </TabsList>

            {/* Overview Tab */}
            <TabsContent value="overview" className="space-y-6">
              {/* Stats Cards */}
              <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6">
                <Card>
                  <CardContent className="p-4">
                    <div className="flex items-center justify-between">
                      <div>
                        <p className="text-sm text-muted-foreground">Total Snippets</p>
                        <p className="text-2xl font-bold">{overviewStats.totalSnippets}</p>
                      </div>
                      <FileText className="h-8 w-8 text-blue-500" />
                    </div>
                  </CardContent>
                </Card>

                <Card>
                  <CardContent className="p-4">
                    <div className="flex items-center justify-between">
                      <div>
                        <p className="text-sm text-muted-foreground">Analyses Run</p>
                        <p className="text-2xl font-bold">{overviewStats.totalAnalyzes}</p>
                      </div>
                      <Zap className="h-8 w-8 text-yellow-500" />
                    </div>
                  </CardContent>
                </Card>

                <Card>
                  <CardContent className="p-4">
                    <div className="flex items-center justify-between">
                      <div>
                        <p className="text-sm text-muted-foreground">Avg Performance</p>
                        <p className="text-2xl font-bold">{overviewStats.avgPerformanceScore}%</p>
                      </div>
                      <TrendingUp className="h-8 w-8 text-green-500" />
                    </div>
                  </CardContent>
                </Card>

                <Card>
                  <CardContent className="p-4">
                    <div className="flex items-center justify-between">
                      <div>
                        <p className="text-sm text-muted-foreground">Issues Found</p>
                        <p className="text-2xl font-bold">23</p>
                      </div>
                      <Database className="h-8 w-8 text-red-500" />
                    </div>
                  </CardContent>
                </Card>
              </div>

              {/* Top Issues */}
              <Card>
                <CardHeader>
                  <CardTitle>Common Performance Issues</CardTitle>
                  <CardDescription>Most frequent issues found in your SQL code</CardDescription>
                </CardHeader>
                <CardContent>
                  <div className="space-y-3">
                    {overviewStats.topIssues.map((issue, index) => (
                      <div key={index} className="flex items-center justify-between p-3 bg-muted rounded-lg">
                        <span className="font-medium">{issue}</span>
                        <span className="text-sm text-muted-foreground">
                          Found in {index === 0 ? '12' : index === 1 ? '8' : '5'} snippets
                        </span>
                      </div>
                    ))}
                  </div>
                </CardContent>
              </Card>
            </TabsContent>

            {/* SQL Analyzer Tab */}
            <TabsContent value="analyzer" className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle>Analyze Existing Snippet</CardTitle>
                  <CardDescription>Select a snippet from your library to analyze its performance</CardDescription>
                </CardHeader>
                <CardContent className="space-y-4">
                  <div className="flex items-center gap-4">
                    <Select value={selectedSnippet} onValueChange={setSelectedSnippet}>
                      <SelectTrigger className="flex-1">
                        <SelectValue placeholder="Select a snippet to analyze..." />
                      </SelectTrigger>
                      <SelectContent>
                        <SelectItem value="snippet1">User Management Query</SelectItem>
                        <SelectItem value="snippet2">Sales Report Procedure</SelectItem>
                        <SelectItem value="snippet3">Inventory Update Script</SelectItem>
                      </SelectContent>
                    </Select>
                    <Button disabled={!selectedSnippet}>
                      <Search className="h-4 w-4 mr-2" />
                      Find Snippets
                    </Button>
                  </div>
                </CardContent>
              </Card>

              {selectedSnippet && (
                <PerformanceAnalyzer snippetId={selectedSnippet} />
              )}
            </TabsContent>

            {/* Custom Analysis Tab */}
            <TabsContent value="custom" className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle>Custom SQL Analysis</CardTitle>
                  <CardDescription>Paste your SQL code here for instant analysis</CardDescription>
                </CardHeader>
                <CardContent className="space-y-4">
                  <Textarea
                    placeholder="Paste your SQL code here..."
                    value={customSQL}
                    onChange={(e: React.ChangeEvent<HTMLTextAreaElement>) => setCustomSQL(e.target.value)}
                    className="min-h-[200px] font-mono"
                  />
                  <Button disabled={!customSQL.trim()} className="w-full">
                    <Zap className="h-4 w-4 mr-2" />
                    Analyze SQL
                  </Button>
                </CardContent>
              </Card>

              {customSQL && (
                <PerformanceAnalyzer sqlContent={customSQL} />
              )}
            </TabsContent>

            {/* Analysis History Tab */}
            <TabsContent value="history" className="space-y-6">
              <Card>
                <CardHeader>
                  <CardTitle>Recent Analyses</CardTitle>
                  <CardDescription>Your recent SQL performance analyses</CardDescription>
                </CardHeader>
                <CardContent>
                  <div className="space-y-4">
                    {recentAnalyzes.map((analysis) => (
                      <div key={analysis.id} className="flex items-center justify-between p-4 border rounded-lg hover:bg-muted/50 transition-colors">
                        <div>
                          <h4 className="font-medium">{analysis.name}</h4>
                          <p className="text-sm text-muted-foreground">
                            Performance Score: {analysis.performanceScore}% • Complexity: {analysis.complexity}
                          </p>
                        </div>
                        <div className="text-right">
                          <p className="text-sm text-muted-foreground">{analysis.analyzed}</p>
                          <Button>
                            View Analysis
                          </Button>
                        </div>
                      </div>
                    ))}
                  </div>
                </CardContent>
              </Card>
            </TabsContent>
          </Tabs>
        </div>
      </div>
    </div>
  )
}


