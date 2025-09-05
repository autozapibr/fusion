
import React from 'react';
import { Button } from '@/components/ui/button';
import { Card } from '@/components/ui/card';
import { Play, Copy, Trash, X } from 'lucide-react';
import { WorkflowNode } from '../types/agent';
import { useWorkflowStore } from '../stores/workflowStore';

interface AgentContextMenuProps {
  node: WorkflowNode;
  position: { x: number; y: number };
  onClose: () => void;
}

export const AgentContextMenu: React.FC<AgentContextMenuProps> = ({
  node,
  position,
  onClose
}) => {
  const { executeNode, duplicateNode, deleteNode } = useWorkflowStore();

  const handleExecute = () => {
    executeNode(node.id);
    onClose();
  };

  const handleDuplicate = () => {
    duplicateNode(node.id);
    onClose();
  };

  const handleDelete = () => {
    // Don't allow deleting the main agent
    if (!node.data.isMainAgent) {
      deleteNode(node.id);
    }
    onClose();
  };

  return (
    <Card 
      className="glass border border-white/20 shadow-glass absolute z-50 p-2 min-w-[180px]"
      style={{
        left: position.x,
        top: position.y,
        transform: 'translate(-50%, -100%)'
      }}
    >
      <div className="flex flex-col gap-1">
        <div className="flex items-center justify-between mb-2">
          <span className="text-xs text-white/70 font-medium">
            {node.data.agent.name}
          </span>
          <Button
            size="sm"
            variant="ghost"
            onClick={onClose}
            className="h-6 w-6 p-0 text-white/50 hover:text-white hover:bg-white/10"
          >
            <X className="w-3 h-3" />
          </Button>
        </div>
        
        <Button
          size="sm"
          variant="ghost"
          onClick={handleExecute}
          disabled={node.data.status === 'processing'}
          className="justify-start text-white/80 hover:text-white hover:bg-orange-500/20 hover:border-orange-500/30"
        >
          <Play className="w-3 h-3 mr-2" />
          Executar
        </Button>
        
        <Button
          size="sm"
          variant="ghost"
          onClick={handleDuplicate}
          className="justify-start text-white/80 hover:text-white hover:bg-blue-500/20 hover:border-blue-500/30"
        >
          <Copy className="w-3 h-3 mr-2" />
          Duplicar
        </Button>
        
        {!node.data.isMainAgent && (
          <Button
            size="sm"
            variant="ghost"
            onClick={handleDelete}
            className="justify-start text-red-400 hover:text-red-300 hover:bg-red-500/20 hover:border-red-500/30"
          >
            <Trash className="w-3 h-3 mr-2" />
            Deletar
          </Button>
        )}
      </div>
    </Card>
  );
};
