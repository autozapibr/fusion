# 🚀 FusiON - Guia Completo de Instalação na VPS

## 📋 Informações da VPS
- **IP**: 31.97.166.18
- **Sistema**: Ubuntu 22.04
- **Usuário**: root
- **Senha**: 4ut0Z@pVPS123
- **Domínio**: https://agente.autozapi.com

## 🎯 Opções de Instalação

### Opção 1: Instalação Completa Automatizada (Recomendada)

```bash
# 1. Conectar à VPS
ssh root@31.97.166.18

# 2. Fazer upload do script
scp install-complete.sh root@31.97.166.18:/root/

# 3. Executar instalação completa
chmod +x install-complete.sh
./install-complete.sh
```

### Opção 2: Instalação por Etapas

```bash
# 1. Conectar à VPS
ssh root@31.97.166.18

# 2. Fazer upload dos scripts
scp agentes.sh setup-fusion.sh root@31.97.166.18:/root/

# 3. Executar instalação base
chmod +x agentes.sh
./agentes.sh

# 4. Configuração final
chmod +x setup-fusion.sh
./setup-fusion.sh
```

## 📦 Scripts Disponíveis

### 1. `install-complete.sh` - Instalação Completa
- ✅ Instala todas as dependências
- ✅ Configura Nginx e SSL
- ✅ Configura PM2
- ✅ Configura firewall
- ✅ Cria estrutura de diretórios
- ✅ Configura monitoramento

### 2. `agentes.sh` - Instalação Base
- ✅ Dependências do sistema
- ✅ Node.js e PM2
- ✅ Nginx e SSL
- ✅ Firewall

### 3. `setup-fusion.sh` - Configuração Final
- 🔧 Upload de arquivos
- 🔧 Configuração do Supabase
- 🔧 Build da aplicação
- 🔧 Permissões

### 4. `upload-fusion.sh` - Upload Automatizado
- 📤 Upload via rsync/scp
- 📤 Backup automático
- 📤 Configuração de permissões
- 📤 Build e restart

### 5. `monitor-fusion.sh` - Monitoramento
- 📊 Status dos serviços
- 📊 Verificação de saúde
- 📊 Logs em tempo real
- 📊 Relatórios

## 🔧 Configuração do Supabase

### 1. Criar Projeto
1. Acesse [https://supabase.com](https://supabase.com)
2. Crie uma nova conta ou faça login
3. Clique em "New Project"
4. Escolha um nome e senha para o banco
5. Aguarde a criação do projeto

### 2. Obter Credenciais
1. No painel do Supabase, vá em **Settings > API**
2. Copie a **URL** e a **anon key**
3. Use essas credenciais no arquivo `.env.production`

### 3. Executar Migrações
Execute as migrações no Supabase SQL Editor:

```sql
-- 1. api_configurations.sql
CREATE TABLE public.api_configurations (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  api_provider TEXT NOT NULL CHECK (api_provider IN ('openai', 'perplexity', 'anthropic', 'google')),
  api_key TEXT NOT NULL,
  is_active BOOLEAN NOT NULL DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  UNIQUE(user_id, api_provider)
);

-- 2. agents.sql
CREATE TABLE public.agents (
  id UUID NOT NULL DEFAULT gen_random_uuid() PRIMARY KEY,
  user_id UUID NOT NULL,
  type TEXT NOT NULL,
  name TEXT NOT NULL,
  description TEXT NOT NULL,
  category TEXT NOT NULL CHECK (category IN ('setup', 'copywriting', 'infoproduct', 'seo', 'document', 'sales')),
  icon TEXT NOT NULL,
  inputs JSONB NOT NULL DEFAULT '[]',
  outputs JSONB NOT NULL DEFAULT '[]',
  config JSONB NOT NULL DEFAULT '{}',
  template TEXT,
  is_active BOOLEAN NOT NULL DEFAULT true,
  is_favorite BOOLEAN NOT NULL DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE NOT NULL DEFAULT now()
);

-- 3. default_agents.sql
-- (Execute o conteúdo do arquivo)

-- 4. headlines_agent.sql
-- (Execute o conteúdo do arquivo)
```

## 📤 Upload dos Arquivos

### Método 1: Upload Automatizado (Recomendado)
```bash
# Do seu computador local
chmod +x upload-fusion.sh
./upload-fusion.sh
```

### Método 2: Upload Manual
```bash
# Via SCP
scp -r /caminho/para/FusiON/* root@31.97.166.18:/var/www/fusion/

# Via Rsync
rsync -avz --progress /caminho/para/FusiON/ root@31.97.166.18:/var/www/fusion/
```

### Método 3: Git Clone
```bash
# Na VPS
cd /var/www/fusion
git clone https://github.com/seu-usuario/FusiON.git .
```

## 🏗️ Build e Deploy

### 1. Instalar Dependências
```bash
cd /var/www/fusion
npm install
```

### 2. Configurar Variáveis de Ambiente
```bash
nano .env.production
# Configure as credenciais do Supabase
```

### 3. Fazer Build
```bash
npm run build
```

### 4. Iniciar Aplicação
```bash
pm2 start ecosystem.config.js
pm2 save
```

## 🔍 Verificação e Monitoramento

### 1. Verificar Status
```bash
# Status geral
monitor-fusion

# Status detalhado
pm2 status
systemctl status nginx
```

### 2. Verificar Logs
```bash
# Logs da aplicação
pm2 logs fusion

# Logs do Nginx
tail -f /var/log/nginx/fusion.error.log
```

### 3. Testar Acesso
- Acesse: https://agente.autozapi.com
- Verifique se a página carrega
- Teste o registro/login

## 🛠️ Comandos Úteis

### Gerenciamento da Aplicação
```bash
# Reiniciar aplicação
pm2 restart fusion

# Parar aplicação
pm2 stop fusion

# Ver logs em tempo real
pm2 logs fusion --follow

# Monitorar recursos
pm2 monit
```

### Gerenciamento do Nginx
```bash
# Recarregar configuração
systemctl reload nginx

# Reiniciar Nginx
systemctl restart nginx

# Testar configuração
nginx -t
```

### Gerenciamento do SSL
```bash
# Renovar certificado
certbot renew

# Verificar certificados
certbot certificates
```

## 🚨 Solução de Problemas

### Problema: Site não carrega
```bash
# Verificar PM2
pm2 status
pm2 logs fusion

# Verificar Nginx
systemctl status nginx
nginx -t

# Verificar SSL
certbot certificates
```

### Problema: Erro de permissões
```bash
# Corrigir permissões
chown -R www-data:www-data /var/www/fusion
chmod -R 755 /var/www/fusion
```

### Problema: Build falha
```bash
# Limpar cache
cd /var/www/fusion
rm -rf node_modules package-lock.json
npm install
npm run build
```

### Problema: Erro de SSL
```bash
# Renovar certificado
certbot renew --force-renewal

# Verificar configuração
nginx -t
systemctl reload nginx
```

## 📊 Monitoramento Contínuo

### 1. Script de Monitoramento
```bash
# Executar monitoramento
chmod +x monitor-fusion.sh
./monitor-fusion.sh
```

### 2. Logs Importantes
- **Aplicação**: `/var/log/pm2/`
- **Nginx**: `/var/log/nginx/`
- **Sistema**: `/var/log/syslog`

### 3. Métricas de Performance
- CPU: `htop`
- Memória: `free -h`
- Disco: `df -h`
- Rede: `netstat -tulpn`

## 🔐 Segurança

### 1. Firewall Configurado
- ✅ SSH (porta 22)
- ✅ HTTP (porta 80)
- ✅ HTTPS (porta 443)
- ❌ Outras portas bloqueadas

### 2. SSL/TLS
- ✅ Let's Encrypt configurado
- ✅ Renovação automática
- ✅ HSTS habilitado
- ✅ Ciphers seguros

### 3. Headers de Segurança
- ✅ X-Frame-Options
- ✅ X-XSS-Protection
- ✅ X-Content-Type-Options
- ✅ Content-Security-Policy

## 🎉 Conclusão

Após seguir todos os passos, o FusiON estará rodando em:
**https://agente.autozapi.com**

### ✅ O que foi configurado:
- Node.js 20.x
- Nginx com SSL
- PM2 para gerenciamento
- Firewall UFW
- Monitoramento
- Logs centralizados
- Renovação automática de SSL

### 🚀 Próximos passos:
1. Configure suas credenciais do Supabase
2. Faça upload dos arquivos do projeto
3. Execute o build
4. Inicie a aplicação
5. Teste o funcionamento

### 📞 Suporte:
- Verifique os logs em caso de problemas
- Use o script de monitoramento
- Consulte a documentação do Supabase
- Teste a conectividade de rede

---

**🎯 O FusiON está pronto para produção!**

