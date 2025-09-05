import { useState, useEffect } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { Agent } from '@/types/agent';
import { useAuth } from '@/contexts/AuthContext';

export function useAgents() {
  const [agents, setAgents] = useState<Agent[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const { user } = useAuth();

  const fetchAgents = async () => {
    console.log('useAgents: user changed:', user?.id);
    if (!user) {
      console.log('useAgents: no user, clearing agents');
      setAgents([]);
      setLoading(false);
      return;
    }

    try {
      console.log('useAgents: fetching agents for user:', user.id);
      setLoading(true);
      const { data, error } = await supabase
        .from('agents')
        .select('*')
        .eq('user_id', user.id)
        .order('created_at', { ascending: true });

      console.log('useAgents: fetched data:', data);

      if (error) throw error;

      const formattedAgents: Agent[] = data.map(agent => ({
        id: agent.id,
        type: agent.type,
        name: agent.name,
        description: agent.description,
        category: agent.category as Agent['category'],
        icon: agent.icon,
        inputs: agent.inputs as unknown as Agent['inputs'],
        outputs: agent.outputs as unknown as Agent['outputs'],
        config: agent.config as unknown as Agent['config'],
        template: agent.template,
        isActive: agent.is_active,
        isFavorite: agent.is_favorite,
      }));

      console.log('useAgents: formatted agents:', formattedAgents);
      setAgents(formattedAgents);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Erro ao carregar agentes');
    } finally {
      setLoading(false);
    }
  };

  const createAgent = async (agentData: Omit<Agent, 'id' | 'isFavorite'>) => {
    if (!user) throw new Error('Usuário não autenticado');

    try {
      console.log('useAgents: creating agent:', agentData.name);
      const { data, error } = await supabase
        .from('agents')
        .insert([{
          user_id: user.id,
          type: agentData.type,
          name: agentData.name,
          description: agentData.description,
          category: agentData.category,
          icon: agentData.icon,
          inputs: agentData.inputs as unknown as any,
          outputs: agentData.outputs as unknown as any,
          config: agentData.config as unknown as any,
          template: agentData.template,
          is_active: agentData.isActive,
          is_favorite: false,
        }])
        .select()
        .single();

      if (error) throw error;

      const newAgent: Agent = {
        id: data.id,
        type: data.type,
        name: data.name,
        description: data.description,
        category: data.category as Agent['category'],
        icon: data.icon,
        inputs: data.inputs as unknown as Agent['inputs'],
        outputs: data.outputs as unknown as Agent['outputs'],
        config: data.config as unknown as Agent['config'],
        template: data.template,
        isActive: data.is_active,
        isFavorite: data.is_favorite,
      };

      console.log('useAgents: agent created successfully:', newAgent);
      setAgents(prev => {
        const updated = [...prev, newAgent];
        console.log('useAgents: updating agents list, new count:', updated.length);
        return updated;
      });
      
      // Force a re-fetch to ensure consistency
      setTimeout(() => {
        console.log('useAgents: forcing refetch after creation');
        fetchAgents();
      }, 500);
      
      return newAgent;
    } catch (err) {
      console.error('useAgents: error creating agent:', err);
      throw new Error(err instanceof Error ? err.message : 'Erro ao criar agente');
    }
  };

  const updateAgent = async (id: string, updates: Partial<Agent>) => {
    if (!user) throw new Error('Usuário não autenticado');

    try {
      const { data, error } = await supabase
        .from('agents')
        .update({
          ...(updates.name && { name: updates.name }),
          ...(updates.description && { description: updates.description }),
          ...(updates.category && { category: updates.category }),
          ...(updates.icon && { icon: updates.icon }),
          ...(updates.inputs && { inputs: updates.inputs as unknown as any }),
          ...(updates.outputs && { outputs: updates.outputs as unknown as any }),
          ...(updates.config && { config: updates.config as unknown as any }),
          ...(updates.template !== undefined && { template: updates.template }),
          ...(updates.isActive !== undefined && { is_active: updates.isActive }),
          ...(updates.isFavorite !== undefined && { is_favorite: updates.isFavorite }),
        })
        .eq('id', id)
        .eq('user_id', user.id)
        .select()
        .single();

      if (error) throw error;

      const updatedAgent: Agent = {
        id: data.id,
        type: data.type,
        name: data.name,
        description: data.description,
        category: data.category as Agent['category'],
        icon: data.icon,
        inputs: data.inputs as unknown as Agent['inputs'],
        outputs: data.outputs as unknown as Agent['outputs'],
        config: data.config as unknown as Agent['config'],
        template: data.template,
        isActive: data.is_active,
        isFavorite: data.is_favorite,
      };

      setAgents(prev => prev.map(agent => agent.id === id ? updatedAgent : agent));
      return updatedAgent;
    } catch (err) {
      throw new Error(err instanceof Error ? err.message : 'Erro ao atualizar agente');
    }
  };

  const deleteAgent = async (id: string) => {
    if (!user) throw new Error('Usuário não autenticado');

    try {
      const { error } = await supabase
        .from('agents')
        .delete()
        .eq('id', id)
        .eq('user_id', user.id);

      if (error) throw error;

      setAgents(prev => prev.filter(agent => agent.id !== id));
    } catch (err) {
      throw new Error(err instanceof Error ? err.message : 'Erro ao deletar agente');
    }
  };

  const initializeDefaultAgents = async () => {
    if (!user) return;

    try {
      // Check if user already has agents
      const { data: existingAgents } = await supabase
        .from('agents')
        .select('id')
        .eq('user_id', user.id)
        .limit(1);

      // Only create default agents if user has none
      if (!existingAgents || existingAgents.length === 0) {
        const { error } = await supabase.rpc('create_default_agents_for_user', {
          user_id_param: user.id
        });

        if (error) throw error;
        await fetchAgents();
      }
    } catch (err) {
      console.error('Erro ao inicializar agentes padrão:', err);
    }
  };

  useEffect(() => {
    fetchAgents();
  }, [user]);

  useEffect(() => {
    if (user && agents.length === 0 && !loading) {
      initializeDefaultAgents();
    }
  }, [user, agents.length, loading]);

  return {
    agents,
    loading,
    error,
    createAgent,
    updateAgent,
    deleteAgent,
    refetch: fetchAgents,
  };
}