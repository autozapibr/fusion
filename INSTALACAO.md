# 🚀 FusiON - Guia de Instalação na VPS

## 📋 Informações da VPS
- **IP**: 31.97.166.18
- **Sistema**: Ubuntu 22.04
- **Usuário**: root
- **Senha**: 4ut0Z@pVPS123
- **Domínio**: https://agente.autozapi.com

## 🔧 Pré-requisitos
- Acesso SSH à VPS
- Arquivos do projeto FusiON
- Conta no Supabase (para banco de dados)
- Chave de API da OpenAI (opcional, pode ser configurada depois)

## 📦 Passo a Passo da Instalação

### 1. Conectar à VPS
```bash
ssh root@31.97.166.18
```

### 2. Fazer Upload dos Scripts
Faça upload dos arquivos `agentes.sh` e `setup-fusion.sh` para a VPS:

```bash
# Do seu computador local
scp agentes.sh root@31.97.166.18:/root/
scp setup-fusion.sh root@31.97.166.18:/root/
```

### 3. Executar o Script de Instalação
```bash
# Na VPS
chmod +x agentes.sh
./agentes.sh
```

Este script irá:
- ✅ Atualizar o sistema
- ✅ Instalar Node.js 20.x
- ✅ Instalar Nginx
- ✅ Configurar firewall (UFW)
- ✅ Instalar PM2
- ✅ Configurar SSL com Let's Encrypt
- ✅ Criar estrutura de diretórios
- ✅ Configurar Nginx como proxy reverso

### 4. Fazer Upload dos Arquivos do Projeto
Após a instalação, você precisa enviar os arquivos do projeto FusiON:

```bash
# Opção 1: SCP (do seu computador local)
scp -r /caminho/para/FusiON/* root@31.97.166.18:/var/www/fusion/

# Opção 2: Rsync (recomendado)
rsync -avz --progress /caminho/para/FusiON/ root@31.97.166.18:/var/www/fusion/

# Opção 3: Git Clone (se o projeto estiver no GitHub)
cd /var/www/fusion
git clone https://github.com/seu-usuario/FusiON.git .
```

### 5. Configuração Final
```bash
# Na VPS
chmod +x setup-fusion.sh
./setup-fusion.sh
```

Este script irá ajudar com:
- 🔧 Configuração do Supabase
- 🏗️ Build da aplicação
- 🔐 Configuração de permissões
- 🔄 Reinicialização dos serviços

## ⚙️ Configuração do Supabase

### 1. Criar Projeto no Supabase
1. Acesse [https://supabase.com](https://supabase.com)
2. Crie uma nova conta ou faça login
3. Clique em "New Project"
4. Escolha um nome e senha para o banco
5. Aguarde a criação do projeto

### 2. Obter Credenciais
1. No painel do Supabase, vá em **Settings > API**
2. Copie a **URL** e a **anon key**
3. Use essas credenciais no script de configuração

### 3. Executar Migrações
As migrações do banco estão na pasta `supabase/migrations/`. Execute-as no Supabase:

1. No painel do Supabase, vá em **SQL Editor**
2. Execute cada arquivo de migração na ordem:
   - `1. api_configurations.sql`
   - `2. agents.sql`
   - `3. default_agents.sql`
   - `4. headlines_agent.sql`

## 🔍 Verificação da Instalação

### 1. Verificar Status dos Serviços
```bash
# Status do PM2
pm2 status

# Status do Nginx
systemctl status nginx

# Status do SSL
certbot certificates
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
- Verifique se a página carrega corretamente
- Teste o registro/login de usuários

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

## 🔧 Configurações Avançadas

### Variáveis de Ambiente
O arquivo `.env.production` está em `/var/www/fusion/.env.production`:

```env
NODE_ENV=production
VITE_APP_TITLE=FusiON
VITE_APP_DESCRIPTION=Editor Visual de Fluxos de Trabalho para Agentes de IA
VITE_SUPABASE_URL=sua_url_do_supabase
VITE_SUPABASE_ANON_KEY=sua_chave_anonima_do_supabase
```

### Configuração do Nginx
O arquivo de configuração está em `/etc/nginx/sites-available/fusion`

### Logs
- **Aplicação**: `/var/log/pm2/`
- **Nginx**: `/var/log/nginx/`
- **Sistema**: `/var/log/syslog`

## 🚨 Solução de Problemas

### Problema: Site não carrega
```bash
# Verificar se o PM2 está rodando
pm2 status

# Verificar logs
pm2 logs fusion

# Verificar Nginx
systemctl status nginx
nginx -t
```

### Problema: Erro de SSL
```bash
# Verificar certificados
certbot certificates

# Renovar certificado
certbot renew --force-renewal
```

### Problema: Erro de permissões
```bash
# Corrigir permissões
chown -R www-data:www-data /var/www/fusion
chmod -R 755 /var/www/fusion
```

### Problema: Build falha
```bash
# Limpar cache do npm
cd /var/www/fusion
rm -rf node_modules package-lock.json
npm install
npm run build
```

## 📞 Suporte

Se encontrar problemas:
1. Verifique os logs primeiro
2. Consulte a documentação do Supabase
3. Verifique se todas as dependências estão instaladas
4. Teste a conectividade de rede

## 🎉 Conclusão

Após seguir todos os passos, o FusiON estará rodando em:
**https://agente.autozapi.com**

A aplicação estará pronta para uso com:
- ✅ SSL configurado
- ✅ Nginx otimizado
- ✅ PM2 gerenciando processos
- ✅ Firewall configurado
- ✅ Renovação automática de SSL
- ✅ Logs centralizados

