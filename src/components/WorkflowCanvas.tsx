
import React, { useCallback, useRef, useEffect, useMemo } from 'react';
import {
  ReactFlow,
  Background,
  Controls,
  MiniMap,
  useNodesState,
  useEdgesState,
  addEdge,
  Connection,
  Edge,
  Node,
  ReactFlowProvider,
  ReactFlowInstance,
  Panel
} from '@xyflow/react';
import '@xyflow/react/dist/style.css';
import { AgentNode } from './AgentNode';
import { ResultNode } from './ResultNode';
import { CustomEdge } from './CustomEdge';
import { useWorkflowStore } from '../stores/workflowStore';
import { useAgents } from '../hooks/useAgents';
import { Agent, WorkflowNode } from '../types/agent';

const nodeTypes = {
  agent: AgentNode,
  result: ResultNode,
};

const edgeTypes = {
  default: CustomEdge,
  smoothstep: CustomEdge,
};

export const WorkflowCanvas: React.FC = () => {
  const {
    nodes,
    edges,
    setNodes,
    setEdges,
    addNode,
    saveWorkflow,
    loadWorkflow,
    workflows,
    currentWorkflow,
    initializeMainAgent
  } = useWorkflowStore();
  
  const { agents } = useAgents();

  const reactFlowWrapper = useRef<HTMLDivElement>(null);
  const [reactFlowInstance, setReactFlowInstance] = React.useState<ReactFlowInstance | null>(null);

  // Cast nodes to Node[] for ReactFlow compatibility
  const reactFlowNodes = nodes as Node[];

  const [localNodes, setLocalNodes, onNodesChange] = useNodesState(reactFlowNodes);
  const [localEdges, setLocalEdges, onEdgesChange] = useEdgesState(edges);

  // Carregar último workflow salvo ou inicializar main agent se não houver workflows
  useEffect(() => {
    if (workflows.length > 0 && !currentWorkflow) {
      // Encontrar o workflow mais recente (assumindo que o último da lista é o mais recente)
      const lastWorkflow = workflows[workflows.length - 1];
      console.log('Carregando último workflow salvo:', lastWorkflow.name);
      loadWorkflow(lastWorkflow.id);
    } else if (nodes.length === 0 && agents.length > 0) {
      console.log('Inicializando agente principal');
      initializeMainAgent(agents);
    }
  }, [workflows, currentWorkflow, nodes.length, loadWorkflow, initializeMainAgent, agents]);

  // Sync with store
  React.useEffect(() => {
    setLocalNodes(nodes as Node[]);
  }, [nodes, setLocalNodes]);

  React.useEffect(() => {
    setLocalEdges(edges);
  }, [edges, setLocalEdges]);

  React.useEffect(() => {
    setNodes(localNodes as any);
  }, [localNodes, setNodes]);

  React.useEffect(() => {
    setEdges(localEdges);
  }, [localEdges, setEdges]);

  const onConnect = useCallback(
    (params: Connection | Edge) => {
      const newEdge = {
        ...params,
        id: `edge-${Date.now()}`,
        type: 'smoothstep',
        animated: true,
        style: { 
          stroke: '#f97316', 
          strokeWidth: 2,
          filter: 'drop-shadow(0 0 6px rgba(249, 115, 22, 0.6))'
        }
      };
      setLocalEdges((eds) => addEdge(newEdge, eds));
      saveWorkflow();
    },
    [setLocalEdges, saveWorkflow]
  );

  const onDragOver = useCallback((event: React.DragEvent) => {
    event.preventDefault();
    event.dataTransfer.dropEffect = 'move';
  }, []);

  const onDrop = useCallback(
    (event: React.DragEvent) => {
      event.preventDefault();

      if (!reactFlowWrapper.current || !reactFlowInstance) {
        console.log('ReactFlow wrapper or instance not ready');
        return;
      }

      const reactFlowBounds = reactFlowWrapper.current.getBoundingClientRect();
      const agentData = event.dataTransfer.getData('application/reactflow');

      if (!agentData) {
        console.log('No agent data found in drop event');
        return;
      }

      try {
        const agent: Agent = JSON.parse(agentData);
        console.log('Dropping agent:', agent);
        
        // Prevent adding multiple setup agents
        if (agent.category === 'setup') {
          console.warn('Setup agent already exists');
          return;
        }

        const position = reactFlowInstance.screenToFlowPosition({
          x: event.clientX - reactFlowBounds.left,
          y: event.clientY - reactFlowBounds.top,
        });

        console.log('Drop position:', position);

        // Add new node using store method - SEM conectar automaticamente
        // O usuário agora pode escolher manualmente onde conectar usando as handles
        addNode(agent, position);
      } catch (error) {
        console.error('Error parsing agent data:', error);
      }
    },
    [reactFlowInstance, addNode]
  );

  const onInit = useCallback((instance: ReactFlowInstance) => {
    console.log('ReactFlow instance initialized');
    setReactFlowInstance(instance);
  }, []);

  return (
    <div className="w-full h-full bg-fusion-darker" ref={reactFlowWrapper}>
      <ReactFlow
        nodes={localNodes}
        edges={localEdges}
        onNodesChange={onNodesChange}
        onEdgesChange={onEdgesChange}
        onConnect={onConnect}
        onInit={onInit}
        onDrop={onDrop}
        onDragOver={onDragOver}
        nodeTypes={nodeTypes}
        edgeTypes={edgeTypes}
        fitView
        proOptions={{ hideAttribution: true }}
        className="bg-fusion-darker"
        style={{
          background: 'radial-gradient(circle at 20% 80%, rgba(249, 115, 22, 0.1) 0%, transparent 50%), radial-gradient(circle at 80% 20%, rgba(234, 88, 12, 0.1) 0%, transparent 50%), radial-gradient(circle at 40% 40%, rgba(220, 38, 38, 0.05) 0%, transparent 50%)'
        }}
        defaultViewport={{ x: 0, y: 0, zoom: 1 }}
        minZoom={0.2}
        maxZoom={4}
        snapToGrid={true}
        snapGrid={[15, 15]}
        nodesDraggable={true}
        elementsSelectable={true}
        zoomOnScroll={true}
        zoomOnPinch={true}
        panOnScroll={true}
        panOnDrag={true}
      >
        <Background 
          color="rgba(255, 255, 255, 0.1)" 
          gap={20} 
          size={1}
          className="opacity-30"
        />
        <Controls 
          className="glass border border-white/10 shadow-glass [&>button]:glass [&>button]:border-white/10 [&>button]:text-white/70 [&>button:hover]:bg-orange-500/20 [&>button:hover]:text-orange-400 [&>button:hover]:border-orange-500/30"
          showInteractive={false}
        />
        <MiniMap 
          className="glass border border-white/10 shadow-glass"
          nodeColor={(node) => {
            if ((node as any).type === 'result') return '#10b981';
            
            const agent = (node as any).data?.agent;
            if (!agent) return '#64748b';
            
            const colorMap = {
              setup: '#f97316',
              copywriting: '#3b82f6',
              infoproduct: '#10b981',
              seo: '#f59e0b',
              document: '#ef4444',
              sales: '#f97316'
            };
            
            return colorMap[agent.category] || '#64748b';
          }}
          maskColor="rgba(0, 0, 0, 0.6)"
          style={{
            background: 'rgba(12, 12, 12, 0.9)',
            border: '1px solid rgba(255, 255, 255, 0.1)'
          }}
        />
      </ReactFlow>
    </div>
  );
};

export const WorkflowCanvasProvider: React.FC = () => {
  return (
    <ReactFlowProvider>
      <WorkflowCanvas />
    </ReactFlowProvider>
  );
};
