"use client"

import type React from "react"

import { useState } from "react"
import { Card, CardContent, CardDescription, CardHeader, CardTitle } from "@/components/ui/card"
import { Button } from "@/components/ui/button"
import { Badge } from "@/components/ui/badge"
import { Progress } from "@/components/ui/progress"
import { Input } from "@/components/ui/input"
import { Label } from "@/components/ui/label"
import { Select, SelectContent, SelectItem, SelectTrigger, SelectValue } from "@/components/ui/select"
import {
  Dialog,
  DialogContent,
  DialogDescription,
  DialogHeader,
  DialogTitle,
  DialogTrigger,
} from "@/components/ui/dialog"
import { Tabs, TabsContent, TabsList, TabsTrigger } from "@/components/ui/tabs"
import { Plus, Edit, Trash2, TrendingUp, AlertTriangle, CheckCircle, DollarSign } from "lucide-react"
import { createBudget, updateBudget, deleteBudget } from "@/lib/actions"

interface Budget {
  id: string
  amount: number
  period: string
  category_id: string
  transaction_categories?: {
    id: string
    name: string
    color: string
    icon: string
  }
}

interface Category {
  id: string
  name: string
  color: string
  icon: string
}

interface Transaction {
  id: string
  amount: number
  date: string
  category_id: string
}

interface BudgetPlanningManagerProps {
  budgets: Budget[]
  categories: Category[]
  transactions: Transaction[]
}

export default function BudgetPlanningManager({ budgets, categories, transactions }: BudgetPlanningManagerProps) {
  const [activeTab, setActiveTab] = useState("overview")
  const [editingBudget, setEditingBudget] = useState<Budget | null>(null)
  const [isCreateDialogOpen, setIsCreateDialogOpen] = useState(false)
  const [isEditDialogOpen, setIsEditDialogOpen] = useState(false)

  const [createState, setCreateState] = useState<{ error?: string; success?: boolean } | null>(null)
  const [updateState, setUpdateState] = useState<{ error?: string; success?: boolean } | null>(null)
  const [deleteState, setDeleteState] = useState<{ error?: string; success?: boolean } | null>(null)
  const [isCreating, setIsCreating] = useState(false)
  const [isUpdating, setIsUpdating] = useState(false)
  const [isDeleting, setIsDeleting] = useState(false)

  // Calculate spending by category for current month
  const currentMonth = new Date().getMonth()
  const currentYear = new Date().getFullYear()

  const currentMonthTransactions = transactions.filter((t) => {
    const transactionDate = new Date(t.date)
    return transactionDate.getMonth() === currentMonth && transactionDate.getFullYear() === currentYear && t.amount < 0 // Only expenses
  })

  const spendingByCategory = new Map()
  currentMonthTransactions.forEach((transaction) => {
    const categoryId = transaction.category_id
    const amount = Math.abs(transaction.amount)
    spendingByCategory.set(categoryId, (spendingByCategory.get(categoryId) || 0) + amount)
  })

  // Calculate budget progress
  const budgetProgress = budgets.map((budget) => {
    const spent = spendingByCategory.get(budget.category_id) || 0
    const percentage = budget.amount > 0 ? (spent / budget.amount) * 100 : 0
    const remaining = Math.max(0, budget.amount - spent)

    return {
      ...budget,
      spent,
      percentage: Math.min(percentage, 100),
      remaining,
      status: percentage > 100 ? "over" : percentage > 80 ? "warning" : "good",
    }
  })

  const totalBudget = budgets.reduce((sum, budget) => sum + budget.amount, 0)
  const totalSpent = budgetProgress.reduce((sum, budget) => sum + budget.spent, 0)
  const totalRemaining = totalBudget - totalSpent

  const handleCreateBudget = async (formData: FormData) => {
    setIsCreating(true)
    setCreateState(null)

    try {
      const result = await createBudget(null, formData)
      setCreateState(result)

      if (result?.success) {
        setIsCreateDialogOpen(false)
      }
    } catch (error) {
      setCreateState({ error: "An unexpected error occurred" })
    } finally {
      setIsCreating(false)
    }
  }

  const handleUpdateBudget = async (formData: FormData) => {
    if (editingBudget) {
      setIsUpdating(true)
      setUpdateState(null)

      try {
        formData.append("budgetId", editingBudget.id)
        const result = await updateBudget(null, formData)
        setUpdateState(result)

        if (result?.success) {
          setIsEditDialogOpen(false)
          setEditingBudget(null)
        }
      } catch (error) {
        setUpdateState({ error: "An unexpected error occurred" })
      } finally {
        setIsUpdating(false)
      }
    }
  }

  const handleDeleteBudget = async (budgetId: string) => {
    setIsDeleting(true)
    setDeleteState(null)

    try {
      const formData = new FormData()
      formData.append("budgetId", budgetId)
      const result = await deleteBudget(null, formData)
      setDeleteState(result)
    } catch (error) {
      setDeleteState({ error: "An unexpected error occurred" })
    } finally {
      setIsDeleting(false)
    }
  }

  return (
    <div className="space-y-6">
      {/* Overview Cards */}
      <div className="grid md:grid-cols-3 gap-6">
        <Card>
          <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
            <CardTitle className="text-sm font-medium">Total Budget</CardTitle>
            <DollarSign className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">${totalBudget.toFixed(2)}</div>
            <p className="text-xs text-muted-foreground">Monthly allocation</p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
            <CardTitle className="text-sm font-medium">Total Spent</CardTitle>
            <TrendingUp className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className="text-2xl font-bold">${totalSpent.toFixed(2)}</div>
            <p className="text-xs text-muted-foreground">This month</p>
          </CardContent>
        </Card>

        <Card>
          <CardHeader className="flex flex-row items-center justify-between space-y-0 pb-2">
            <CardTitle className="text-sm font-medium">Remaining</CardTitle>
            <CheckCircle className="h-4 w-4 text-muted-foreground" />
          </CardHeader>
          <CardContent>
            <div className={`text-2xl font-bold ${totalRemaining >= 0 ? "text-green-600" : "text-red-600"}`}>
              ${totalRemaining.toFixed(2)}
            </div>
            <p className="text-xs text-muted-foreground">Available to spend</p>
          </CardContent>
        </Card>
      </div>

      <Tabs value={activeTab} onValueChange={setActiveTab}>
        <div className="flex justify-between items-center">
          <TabsList>
            <TabsTrigger value="overview">Overview</TabsTrigger>
            <TabsTrigger value="manage">Manage Budgets</TabsTrigger>
          </TabsList>

          <Dialog open={isCreateDialogOpen} onOpenChange={setIsCreateDialogOpen}>
            <DialogTrigger asChild>
              <Button className="bg-blue-600 hover:bg-blue-700">
                <Plus className="h-4 w-4 mr-2" />
                Create Budget
              </Button>
            </DialogTrigger>
            <DialogContent>
              <DialogHeader>
                <DialogTitle>Create New Budget</DialogTitle>
                <DialogDescription>Set a spending limit for a category to help track your expenses.</DialogDescription>
              </DialogHeader>
              <BudgetForm
                categories={categories}
                onSubmit={handleCreateBudget}
                error={createState?.error}
                isLoading={isCreating}
              />
            </DialogContent>
          </Dialog>
        </div>

        <TabsContent value="overview" className="space-y-6">
          {budgetProgress.length > 0 ? (
            <div className="grid gap-4">
              {budgetProgress.map((budget) => (
                <Card key={budget.id}>
                  <CardContent className="pt-6">
                    <div className="flex items-center justify-between mb-4">
                      <div className="flex items-center space-x-3">
                        <div
                          className="w-3 h-3 rounded-full"
                          style={{ backgroundColor: budget.transaction_categories?.color || "#6b7280" }}
                        />
                        <div>
                          <h3 className="font-medium">{budget.transaction_categories?.name || "Unknown Category"}</h3>
                          <p className="text-sm text-gray-500">Monthly budget</p>
                        </div>
                      </div>
                      <Badge
                        variant={
                          budget.status === "over"
                            ? "destructive"
                            : budget.status === "warning"
                              ? "default"
                              : "secondary"
                        }
                      >
                        {budget.status === "over"
                          ? "Over Budget"
                          : budget.status === "warning"
                            ? "Near Limit"
                            : "On Track"}
                      </Badge>
                    </div>

                    <div className="space-y-2">
                      <div className="flex justify-between text-sm">
                        <span>Spent: ${budget.spent.toFixed(2)}</span>
                        <span>Budget: ${budget.amount.toFixed(2)}</span>
                      </div>
                      <Progress
                        value={budget.percentage}
                        className={`h-2 ${
                          budget.status === "over"
                            ? "[&>div]:bg-red-500"
                            : budget.status === "warning"
                              ? "[&>div]:bg-orange-500"
                              : "[&>div]:bg-green-500"
                        }`}
                      />
                      <div className="flex justify-between text-xs text-gray-500">
                        <span>{budget.percentage.toFixed(1)}% used</span>
                        <span>${budget.remaining.toFixed(2)} remaining</span>
                      </div>
                    </div>
                  </CardContent>
                </Card>
              ))}
            </div>
          ) : (
            <Card>
              <CardContent className="text-center py-12">
                <AlertTriangle className="h-12 w-12 text-gray-400 mx-auto mb-4" />
                <h3 className="text-lg font-medium text-gray-900 mb-2">No Budgets Created</h3>
                <p className="text-gray-500 mb-6">
                  Start by creating your first budget to track spending in different categories.
                </p>
                <Button onClick={() => setIsCreateDialogOpen(true)} className="bg-blue-600 hover:bg-blue-700">
                  <Plus className="h-4 w-4 mr-2" />
                  Create Your First Budget
                </Button>
              </CardContent>
            </Card>
          )}
        </TabsContent>

        <TabsContent value="manage" className="space-y-6">
          <Card>
            <CardHeader>
              <CardTitle>Manage Budgets</CardTitle>
              <CardDescription>Edit, update, or delete your existing budgets.</CardDescription>
            </CardHeader>
            <CardContent>
              {budgets.length > 0 ? (
                <div className="space-y-4">
                  {budgets.map((budget) => (
                    <div key={budget.id} className="flex items-center justify-between p-4 border rounded-lg">
                      <div className="flex items-center space-x-3">
                        <div
                          className="w-3 h-3 rounded-full"
                          style={{ backgroundColor: budget.transaction_categories?.color || "#6b7280" }}
                        />
                        <div>
                          <h4 className="font-medium">{budget.transaction_categories?.name || "Unknown Category"}</h4>
                          <p className="text-sm text-gray-500">
                            ${budget.amount.toFixed(2)} / {budget.period}
                          </p>
                        </div>
                      </div>
                      <div className="flex items-center space-x-2">
                        <Button
                          variant="outline"
                          size="sm"
                          onClick={() => {
                            setEditingBudget(budget)
                            setIsEditDialogOpen(true)
                          }}
                        >
                          <Edit className="h-4 w-4" />
                        </Button>
                        <Button
                          variant="outline"
                          size="sm"
                          onClick={() => handleDeleteBudget(budget.id)}
                          disabled={isDeleting}
                        >
                          <Trash2 className="h-4 w-4" />
                        </Button>
                      </div>
                    </div>
                  ))}
                </div>
              ) : (
                <div className="text-center py-8">
                  <p className="text-gray-500">No budgets to manage.</p>
                </div>
              )}
            </CardContent>
          </Card>
        </TabsContent>
      </Tabs>

      {/* Edit Budget Dialog */}
      <Dialog open={isEditDialogOpen} onOpenChange={setIsEditDialogOpen}>
        <DialogContent>
          <DialogHeader>
            <DialogTitle>Edit Budget</DialogTitle>
            <DialogDescription>Update the budget amount or period for this category.</DialogDescription>
          </DialogHeader>
          {editingBudget && (
            <BudgetForm
              categories={categories}
              initialData={editingBudget}
              onSubmit={handleUpdateBudget}
              error={updateState?.error}
              isLoading={isUpdating}
            />
          )}
        </DialogContent>
      </Dialog>
    </div>
  )
}

function BudgetForm({
  categories,
  initialData,
  onSubmit,
  error,
  isLoading,
}: {
  categories: Category[]
  initialData?: Budget
  onSubmit: (formData: FormData) => void
  error?: string
  isLoading?: boolean
}) {
  const [selectedCategory, setSelectedCategory] = useState(initialData?.category_id || "")
  const [amount, setAmount] = useState(initialData?.amount?.toString() || "")
  const [period, setPeriod] = useState(initialData?.period || "monthly")

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault()
    const formData = new FormData()
    formData.append("categoryId", selectedCategory)
    formData.append("amount", amount)
    formData.append("period", period)
    onSubmit(formData)
  }

  return (
    <form onSubmit={handleSubmit} className="space-y-4">
      <div className="space-y-2">
        <Label htmlFor="category">Category</Label>
        <Select value={selectedCategory} onValueChange={setSelectedCategory} disabled={!!initialData}>
          <SelectTrigger>
            <SelectValue placeholder="Select a category" />
          </SelectTrigger>
          <SelectContent>
            {categories.map((category) => (
              <SelectItem key={category.id} value={category.id}>
                <div className="flex items-center space-x-2">
                  <div className="w-3 h-3 rounded-full" style={{ backgroundColor: category.color }} />
                  <span>{category.name}</span>
                </div>
              </SelectItem>
            ))}
          </SelectContent>
        </Select>
      </div>

      <div className="space-y-2">
        <Label htmlFor="amount">Budget Amount</Label>
        <Input
          id="amount"
          type="number"
          step="0.01"
          min="0"
          placeholder="0.00"
          value={amount}
          onChange={(e) => setAmount(e.target.value)}
          required
        />
      </div>

      <div className="space-y-2">
        <Label htmlFor="period">Period</Label>
        <Select value={period} onValueChange={setPeriod}>
          <SelectTrigger>
            <SelectValue />
          </SelectTrigger>
          <SelectContent>
            <SelectItem value="weekly">Weekly</SelectItem>
            <SelectItem value="monthly">Monthly</SelectItem>
            <SelectItem value="quarterly">Quarterly</SelectItem>
            <SelectItem value="yearly">Yearly</SelectItem>
          </SelectContent>
        </Select>
      </div>

      {error && (
        <div className="bg-red-50 border border-red-200 text-red-700 px-4 py-3 rounded-lg text-sm">{error}</div>
      )}

      <div className="flex justify-end space-x-2">
        <Button type="submit" className="bg-blue-600 hover:bg-blue-700" disabled={isLoading}>
          {isLoading ? "Saving..." : initialData ? "Update Budget" : "Create Budget"}
        </Button>
      </div>
    </form>
  )
}
