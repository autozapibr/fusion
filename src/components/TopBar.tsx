import React, { useState, useEffect } from 'react';
import { Play, Settings, Save, RotateCcw, Loader2, FileText, Plus, LogOut, User } from 'lucide-react';
import { Button } from '@/components/ui/button';
import { Badge } from '@/components/ui/badge';
import { Input } from '@/components/ui/input';
import { useWorkflowStore } from '../stores/workflowStore';
import { ConfigurationDialog } from './ConfigurationDialog';
import { useVisualExecution } from '../hooks/useVisualExecution';
import { ResultsModal } from './ResultsModal';
import { WorkflowSelector } from './WorkflowSelector';
import { useAuth } from '@/contexts/AuthContext';
import {
  DropdownMenu,
  DropdownMenuContent,
  DropdownMenuItem,
  DropdownMenuTrigger,
} from '@/components/ui/dropdown-menu';

export const TopBar: React.FC = () => {
  const { 
    resetExecution, 
    saveWorkflow, 
    currentWorkflow, 
    nodes,
    edges, 
    createWorkflow,
    searchTerm,
    setSearchTerm 
  } = useWorkflowStore();
  const { executeWorkflowVisually, isExecuting, results, currentNodeId } = useVisualExecution();
  const { user, signOut } = useAuth();
  
  const [configOpen, setConfigOpen] = useState(false);
  const [showResults, setShowResults] = useState(false);
  const [hasUnsavedChanges, setHasUnsavedChanges] = useState(false);
  const [isSaving, setIsSaving] = useState(false);
  const [saveSuccess, setSaveSuccess] = useState(false);
  
  const handleCreateWorkflow = () => {
    const name = `Workflow ${nodes.length + 1}`;
    const description = 'Novo workflow de agentes';
    createWorkflow(name, description);
  };

  const handleSignOut = async () => {
    await signOut();
  };
  
  // Reseta o estado do modal quando não houver resultados
  const handleExecute = async () => {
    setShowResults(false); // Reseta o modal antes de executar
    await executeWorkflowVisually();
    if (results.length > 0) {
      setShowResults(true);
    }
  };

  React.useEffect(() => {
    if (results.length === 0) {
      setShowResults(false);
    }
  }, [results.length]);

  // Detectar alterações não salvas
  useEffect(() => {
    if (currentWorkflow) {
      setHasUnsavedChanges(true);
    }
  }, [nodes, edges]);

  // Resetar o feedback de sucesso após 2 segundos
  useEffect(() => {
    if (saveSuccess) {
      const timer = setTimeout(() => {
        setSaveSuccess(false);
      }, 2000);
      return () => clearTimeout(timer);
    }
  }, [saveSuccess]);

  return (
    <>
      <div className="h-16 border-b bg-background/95 backdrop-blur supports-[backdrop-filter]:bg-background/60 flex items-center justify-between px-6 sticky top-0 z-30">
        {/* Left side - Logo and project info */}
        <div className="flex items-center gap-4">
          <div className="flex items-center gap-3">
            <div className="w-8 h-8 bg-gradient-to-br from-orange-500 to-orange-600 rounded-lg flex items-center justify-center shadow-lg">
              <span className="text-white font-bold text-sm">⚡</span>
            </div>
            <h1 className="font-semibold text-lg">FusiON</h1>
          </div>
          
          <Button
            size="sm"
            variant="outline"
            onClick={handleCreateWorkflow}
            className="gap-2"
          >
            <Plus className="w-4 h-4" />
            Novo Workflow
          </Button>

          <WorkflowSelector />
        </div>

        {/* Center - Execution status */}
        <div className="flex items-center gap-4 flex-1 max-w-md mx-4">
          {isExecuting && (
            <div className="flex items-center gap-2 text-orange-500">
              <Loader2 className="w-4 h-4 animate-spin" />
              <span className="text-sm font-medium">
                Executando: {currentNodeId ? nodes.find(n => n.id === currentNodeId)?.data.agent.name : 'Workflow'}
              </span>
            </div>
          )}
          
          {results.length > 0 && !isExecuting && (
            <div className="flex items-center gap-2 text-green-500">
              <div className="w-2 h-2 bg-green-500 rounded-full"></div>
              <span className="text-sm font-medium">
                Workflow concluído - {results.length} agentes processados
              </span>
            </div>
          )}
        </div>

        {/* Right side - Actions */}
        <div className="flex items-center gap-3">
          <Button
            size="sm"
            variant="ghost"
            onClick={() => {
              console.log('Clicou em Ver Resultados');
              setShowResults(true);
            }}
            disabled={results.length === 0}
            className="gap-2"
          >
            <FileText className="w-4 h-4" />
            Ver Resultados
          </Button>
          
          <Button
            size="sm"
            variant="ghost"
            onClick={() => {
              setIsSaving(true);
              saveWorkflow();
              setHasUnsavedChanges(false);
              setSaveSuccess(true);
              setIsSaving(false);
            }}
            className={`gap-2 ${saveSuccess ? "bg-green-500 hover:bg-green-600 text-white" : ""}`}
            disabled={isSaving || !currentWorkflow}
          >
            {isSaving ? (
              <Loader2 className="w-4 h-4 animate-spin" />
            ) : saveSuccess ? (
              <div className="flex items-center gap-2">
                <div className="w-4 h-4 text-white">✓</div>
                Salvo
              </div>
            ) : (
              <>
                <Save className="w-4 h-4" />
                {hasUnsavedChanges ? "Salvar alterações" : "Salvar"}
              </>
            )}
          </Button>
          
          {results.length > 0 && (
            <Button
              size="sm"
              variant="outline"
              onClick={() => {
                resetExecution();
                setShowResults(false);
              }}
              className="gap-2"
            >
              <RotateCcw className="w-4 h-4" />
              Reset
            </Button>
          )}
          
          <Button
            size="sm"
            onClick={executeWorkflowVisually}
            disabled={isExecuting}
            variant="default"
            className="gap-2 bg-gradient-to-r from-orange-500 to-orange-600 hover:from-orange-600 hover:to-orange-700"
          >
            <Play className="w-4 h-4" />
            {isExecuting ? 'Executando...' : 'Executar Workflow'}
          </Button>

          <Button
            size="sm"
            variant="outline"
            onClick={() => setConfigOpen(true)}
            className="gap-2"
          >
            <Settings className="w-4 h-4" />
            Configurações
          </Button>

          <DropdownMenu>
            <DropdownMenuTrigger asChild>
              <Button variant="outline" size="sm">
                <User className="h-4 w-4" />
              </Button>
            </DropdownMenuTrigger>
            <DropdownMenuContent align="end">
              <DropdownMenuItem className="text-sm text-muted-foreground">
                {user?.email}
              </DropdownMenuItem>
              <DropdownMenuItem onClick={handleSignOut}>
                <LogOut className="mr-2 h-4 w-4" />
                Sair
              </DropdownMenuItem>
            </DropdownMenuContent>
          </DropdownMenu>
        </div>
      </div>
      
      <ConfigurationDialog open={configOpen} onOpenChange={setConfigOpen} />
      
      <ResultsModal
        results={results}
        open={showResults}
        onOpenChange={setShowResults}
      />
    </>
  );
};
