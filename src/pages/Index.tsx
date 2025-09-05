
import React, { useState } from 'react';
import { Sidebar } from '../components/Sidebar';
import { WorkflowCanvasProvider } from '../components/WorkflowCanvas';
import { PropertyPanel } from '../components/PropertyPanel';
import { TopBar } from '../components/TopBar';
import { PanelToggleButtons } from '../components/PanelToggleButtons';
import { Agent } from '../types/agent';

const Index = () => {
  const [isLeftPanelVisible, setIsLeftPanelVisible] = useState(true);
  const [isRightPanelVisible, setIsRightPanelVisible] = useState(true);

  const handleAgentDrag = (agent: Agent) => {
    console.log('Agent dragged:', agent);
  };

  const toggleLeftPanel = () => {
    setIsLeftPanelVisible(prev => !prev);
  };

  const toggleRightPanel = () => {
    setIsRightPanelVisible(prev => !prev);
  };

  return (
    <div className="h-screen flex flex-col bg-slate-900">
      <TopBar />
      
      <div className="flex-1 overflow-hidden relative">
        <div className="flex h-full">
          {/* Sidebar Panel */}
          <div className={`transition-all duration-300 ease-in-out ${
            isLeftPanelVisible ? 'w-80' : 'w-0'
          } overflow-hidden`}>
            <div className="w-80 h-full">
              <Sidebar onAgentDrag={handleAgentDrag} />
            </div>
          </div>
          
          {/* Main Canvas Panel */}
          <div className="flex-1 h-full relative bg-slate-900">
            <WorkflowCanvasProvider />
          </div>
          
          {/* Property Panel */}
          <div className={`transition-all duration-300 ease-in-out ${
            isRightPanelVisible ? 'w-80' : 'w-0'
          } overflow-hidden`}>
            <div className="w-80 h-full">
              <PropertyPanel />
            </div>
          </div>
        </div>

        {/* Panel Toggle Buttons */}
        <PanelToggleButtons
          isLeftPanelVisible={isLeftPanelVisible}
          isRightPanelVisible={isRightPanelVisible}
          onToggleLeftPanel={toggleLeftPanel}
          onToggleRightPanel={toggleRightPanel}
        />
      </div>
    </div>
  );
};

export default Index;
