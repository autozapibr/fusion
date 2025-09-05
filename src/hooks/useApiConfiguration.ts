import { useState, useEffect } from 'react';
import { supabase } from '@/integrations/supabase/client';
import { useAuth } from '@/contexts/AuthContext';

export interface ApiConfiguration {
  id?: string;
  api_provider: 'openai' | 'perplexity' | 'anthropic' | 'google';
  api_key: string;
  is_active: boolean;
}

export interface Configuration {
  apiKey: string;
  model: string;
}

const DEFAULT_CONFIG: Configuration = {
  apiKey: '',
  model: 'gpt-4.1-2025-04-14'
};

export const useConfiguration = () => {
  const [config, setConfig] = useState<Configuration>(DEFAULT_CONFIG);
  const [loading, setLoading] = useState(true);
  const { user } = useAuth();

  // Carregar configurações do banco de dados
  useEffect(() => {
    if (!user) {
      setConfig(DEFAULT_CONFIG);
      setLoading(false);
      return;
    }

    loadConfigFromDatabase();
  }, [user]);

  const loadConfigFromDatabase = async () => {
    try {
      setLoading(true);
      
      // Buscar configuração ativa do OpenAI para o usuário
      const { data, error } = await supabase
        .from('api_configurations')
        .select('*')
        .eq('user_id', user?.id)
        .eq('api_provider', 'openai')
        .eq('is_active', true)
        .maybeSingle();

      if (error) {
        console.error('Erro ao carregar configuração:', error);
        setConfig(DEFAULT_CONFIG);
        return;
      }

      if (data) {
        setConfig({
          apiKey: data.api_key,
          model: DEFAULT_CONFIG.model // Por enquanto mantemos o modelo padrão
        });
      } else {
        // Se não há configuração no DB, verificar localStorage para migração
        const savedConfig = localStorage.getItem('ai-agents-config');
        if (savedConfig) {
          try {
            const parsed = JSON.parse(savedConfig);
            if (parsed.apiKey) {
              // Migrar do localStorage para o banco
              await saveConfigToDatabase('openai', parsed.apiKey);
              setConfig(parsed);
              // Remover do localStorage após migração
              localStorage.removeItem('ai-agents-config');
              console.log('Configuração migrada do localStorage para o banco de dados');
            }
          } catch (error) {
            console.error('Erro ao migrar configuração do localStorage:', error);
          }
        }
        setConfig(DEFAULT_CONFIG);
      }
    } catch (error) {
      console.error('Erro ao carregar configuração:', error);
      setConfig(DEFAULT_CONFIG);
    } finally {
      setLoading(false);
    }
  };

  const saveConfigToDatabase = async (provider: string, apiKey: string) => {
    if (!user) {
      console.error('Usuário não autenticado');
      return false;
    }

    try {
      // Usar upsert para inserir ou atualizar
      const { error } = await supabase
        .from('api_configurations')
        .upsert({
          user_id: user.id,
          api_provider: provider,
          api_key: apiKey,
          is_active: true
        }, {
          onConflict: 'user_id,api_provider',
          ignoreDuplicates: false
        });

      if (error) {
        console.error('Erro ao salvar configuração no banco:', error);
        return false;
      }

      console.log('Configuração salva no banco de dados com sucesso');
      return true;
    } catch (error) {
      console.error('Erro ao salvar configuração:', error);
      return false;
    }
  };

  const updateConfig = async (newConfig: Partial<Configuration>) => {
    if (!user) {
      console.error('Usuário não autenticado');
      return;
    }

    const updatedConfig = { ...config, ...newConfig };
    
    // Se tem uma nova chave de API, salvar no banco
    if (newConfig.apiKey && newConfig.apiKey !== config.apiKey) {
      const success = await saveConfigToDatabase('openai', newConfig.apiKey);
      if (!success) {
        console.error('Falha ao salvar configuração no banco de dados');
        return;
      }
    }
    
    setConfig(updatedConfig);
    console.log('Configuração atualizada com sucesso');
  };

  const getApiKey = async (provider: 'openai' | 'perplexity' | 'anthropic' | 'google' = 'openai'): Promise<string | null> => {
    if (!user) return null;

    try {
      const { data, error } = await supabase
        .from('api_configurations')
        .select('api_key')
        .eq('user_id', user.id)
        .eq('api_provider', provider)
        .eq('is_active', true)
        .maybeSingle();

      if (error) {
        console.error('Erro ao buscar chave da API:', error);
        return null;
      }

      return data?.api_key || null;
    } catch (error) {
      console.error('Erro ao buscar chave da API:', error);
      return null;
    }
  };

  return {
    config,
    updateConfig,
    getApiKey,
    loading
  };
};