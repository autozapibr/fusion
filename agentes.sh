#!/bin/bash

# =============================================================================
# FusiON - Script de Instalação Automatizada
# =============================================================================
# Este script instala e configura o FusiON em uma VPS Ubuntu 22.04
# Domínio: https://agente.autozapi.com
# =============================================================================

set -e  # Exit on any error

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Configurações
DOMAIN="agente.autozapi.com"
APP_NAME="fusion"
APP_DIR="/var/www/$APP_NAME"
NGINX_SITES_AVAILABLE="/etc/nginx/sites-available"
NGINX_SITES_ENABLED="/etc/nginx/sites-enabled"
REPO_URL="https://github.com/seu-usuario/FusiON.git"  # Atualize com seu repositório

# Função para logging
log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
    exit 1
}

warning() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

info() {
    echo -e "${BLUE}[INFO] $1${NC}"
}

# Função para verificar se o comando existe
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Função para instalar Node.js
install_nodejs() {
    log "Instalando Node.js 20.x..."
    
    if command_exists node; then
        NODE_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
        if [ "$NODE_VERSION" -ge 20 ]; then
            info "Node.js já está instalado (versão $(node --version))"
            return 0
        fi
    fi
    
    # Instalar Node.js 20.x via NodeSource
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    apt-get install -y nodejs
    
    # Verificar instalação
    if command_exists node && command_exists npm; then
        log "Node.js $(node --version) e npm $(npm --version) instalados com sucesso"
    else
        error "Falha na instalação do Node.js"
    fi
}

# Função para instalar dependências do sistema
install_system_dependencies() {
    log "Atualizando sistema e instalando dependências..."
    
    # Atualizar sistema
    apt-get update -y
    apt-get upgrade -y
    
    # Instalar dependências essenciais
    apt-get install -y \
        curl \
        wget \
        git \
        unzip \
        software-properties-common \
        apt-transport-https \
        ca-certificates \
        gnupg \
        lsb-release \
        build-essential \
        nginx \
        certbot \
        python3-certbot-nginx \
        ufw \
        htop \
        nano \
        vim
    
    log "Dependências do sistema instaladas com sucesso"
}

# Função para configurar firewall
setup_firewall() {
    log "Configurando firewall (UFW)..."
    
    # Resetar regras
    ufw --force reset
    
    # Política padrão
    ufw default deny incoming
    ufw default allow outgoing
    
    # Permitir SSH
    ufw allow ssh
    
    # Permitir HTTP e HTTPS
    ufw allow 80/tcp
    ufw allow 443/tcp
    
    # Habilitar firewall
    ufw --force enable
    
    log "Firewall configurado com sucesso"
}

# Função para instalar PM2
install_pm2() {
    log "Instalando PM2..."
    
    if command_exists pm2; then
        info "PM2 já está instalado"
        return 0
    fi
    
    npm install -g pm2
    
    # Configurar PM2 para inicializar com o sistema
    pm2 startup systemd -u root --hp /root
    pm2 save
    
    log "PM2 instalado e configurado com sucesso"
}

# Função para clonar e configurar a aplicação
setup_application() {
    log "Configurando aplicação FusiON..."
    
    # Criar diretório da aplicação
    mkdir -p $APP_DIR
    cd $APP_DIR
    
    # Se o diretório já existe e tem conteúdo, fazer backup
    if [ -d ".git" ]; then
        warning "Diretório da aplicação já existe. Fazendo backup..."
        cp -r $APP_DIR ${APP_DIR}_backup_$(date +%Y%m%d_%H%M%S)
    fi
    
    # Clonar repositório (você precisa atualizar a URL)
    if [ ! -d ".git" ]; then
        info "Clonando repositório..."
        # git clone $REPO_URL .
        # Por enquanto, vamos criar a estrutura manualmente
        warning "Por favor, faça upload dos arquivos do projeto para $APP_DIR"
        warning "Ou atualize a variável REPO_URL no script com o repositório correto"
    else
        info "Atualizando repositório..."
        git pull origin main
    fi
    
    # Instalar dependências
    if [ -f "package.json" ]; then
        log "Instalando dependências do projeto..."
        npm install
        
        # Build da aplicação
        log "Fazendo build da aplicação..."
        npm run build
    else
        warning "package.json não encontrado. Certifique-se de que os arquivos estão no diretório correto."
    fi
    
    # Definir permissões
    chown -R www-data:www-data $APP_DIR
    chmod -R 755 $APP_DIR
    
    log "Aplicação configurada com sucesso"
}

# Função para configurar Nginx
setup_nginx() {
    log "Configurando Nginx..."
    
    # Remover configuração padrão
    rm -f $NGINX_SITES_ENABLED/default
    
    # Criar configuração para o FusiON
    cat > $NGINX_SITES_AVAILABLE/$APP_NAME << EOF
server {
    listen 80;
    server_name $DOMAIN;
    
    # Redirecionar HTTP para HTTPS
    return 301 https://\$server_name\$request_uri;
}

server {
    listen 443 ssl http2;
    server_name $DOMAIN;
    
    # SSL será configurado pelo Certbot
    # ssl_certificate /etc/letsencrypt/live/$DOMAIN/fullchain.pem;
    # ssl_certificate_key /etc/letsencrypt/live/$DOMAIN/privkey.pem;
    
    # Configurações de segurança
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
    
    # Configurações de performance
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied expired no-cache no-store private must-revalidate auth;
    gzip_types text/plain text/css text/xml text/javascript application/x-javascript application/xml+rss application/javascript;
    
    # Root directory
    root $APP_DIR/dist;
    index index.html;
    
    # Configuração para SPA (Single Page Application)
    location / {
        try_files \$uri \$uri/ /index.html;
        
        # Cache para assets estáticos
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }
    
    # Configuração para API (se necessário)
    location /api/ {
        proxy_pass http://localhost:3000;
        proxy_http_version 1.1;
        proxy_set_header Upgrade \$http_upgrade;
        proxy_set_header Connection 'upgrade';
        proxy_set_header Host \$host;
        proxy_set_header X-Real-IP \$remote_addr;
        proxy_set_header X-Forwarded-For \$proxy_add_x_forwarded_for;
        proxy_set_header X-Forwarded-Proto \$scheme;
        proxy_cache_bypass \$http_upgrade;
    }
    
    # Logs
    access_log /var/log/nginx/$APP_NAME.access.log;
    error_log /var/log/nginx/$APP_NAME.error.log;
}
EOF
    
    # Habilitar site
    ln -sf $NGINX_SITES_AVAILABLE/$APP_NAME $NGINX_SITES_ENABLED/
    
    # Testar configuração
    nginx -t
    
    # Recarregar Nginx
    systemctl reload nginx
    
    log "Nginx configurado com sucesso"
}

# Função para configurar SSL
setup_ssl() {
    log "Configurando SSL com Let's Encrypt..."
    
    # Parar Nginx temporariamente
    systemctl stop nginx
    
    # Obter certificado SSL
    certbot certonly --standalone -d $DOMAIN --non-interactive --agree-tos --email admin@$DOMAIN
    
    # Atualizar configuração do Nginx com SSL
    sed -i "s/# ssl_certificate/ssl_certificate/g" $NGINX_SITES_AVAILABLE/$APP_NAME
    sed -i "s/# ssl_certificate_key/ssl_certificate_key/g" $NGINX_SITES_AVAILABLE/$APP_NAME
    
    # Adicionar configurações SSL adicionais
    cat >> $NGINX_SITES_AVAILABLE/$APP_NAME << EOF
    
    # Configurações SSL adicionais
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
EOF
    
    # Testar configuração
    nginx -t
    
    # Iniciar Nginx
    systemctl start nginx
    
    # Configurar renovação automática
    (crontab -l 2>/dev/null; echo "0 12 * * * /usr/bin/certbot renew --quiet") | crontab -
    
    log "SSL configurado com sucesso"
}

# Função para configurar variáveis de ambiente
setup_environment() {
    log "Configurando variáveis de ambiente..."
    
    # Criar arquivo .env para produção
    cat > $APP_DIR/.env.production << EOF
# Configurações de Produção
NODE_ENV=production
VITE_APP_TITLE=FusiON
VITE_APP_DESCRIPTION=Editor Visual de Fluxos de Trabalho para Agentes de IA

# Supabase (você precisa configurar com suas credenciais)
VITE_SUPABASE_URL=your_supabase_url_here
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key_here

# OpenAI (será configurado pelos usuários via interface)
# VITE_OPENAI_API_KEY=your_openai_api_key_here
EOF
    
    # Criar arquivo de configuração do PM2
    cat > $APP_DIR/ecosystem.config.js << EOF
module.exports = {
  apps: [{
    name: '$APP_NAME',
    script: 'npm',
    args: 'run preview',
    cwd: '$APP_DIR',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '1G',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    error_file: '/var/log/pm2/$APP_NAME-error.log',
    out_file: '/var/log/pm2/$APP_NAME-out.log',
    log_file: '/var/log/pm2/$APP_NAME-combined.log',
    time: true
  }]
};
EOF
    
    log "Variáveis de ambiente configuradas"
}

# Função para iniciar a aplicação
start_application() {
    log "Iniciando aplicação..."
    
    cd $APP_DIR
    
    # Iniciar com PM2
    pm2 start ecosystem.config.js
    
    # Salvar configuração do PM2
    pm2 save
    
    log "Aplicação iniciada com sucesso"
}

# Função para verificar status
check_status() {
    log "Verificando status dos serviços..."
    
    echo -e "\n${BLUE}=== STATUS DOS SERVIÇOS ===${NC}"
    
    # Status do Nginx
    if systemctl is-active --quiet nginx; then
        echo -e "${GREEN}✓ Nginx: Ativo${NC}"
    else
        echo -e "${RED}✗ Nginx: Inativo${NC}"
    fi
    
    # Status do PM2
    if command_exists pm2; then
        echo -e "${GREEN}✓ PM2: Instalado${NC}"
        pm2 status
    else
        echo -e "${RED}✗ PM2: Não instalado${NC}"
    fi
    
    # Status do SSL
    if [ -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
        echo -e "${GREEN}✓ SSL: Configurado${NC}"
    else
        echo -e "${RED}✗ SSL: Não configurado${NC}"
    fi
    
    # Status da aplicação
    if [ -d "$APP_DIR" ] && [ -f "$APP_DIR/package.json" ]; then
        echo -e "${GREEN}✓ Aplicação: Instalada${NC}"
    else
        echo -e "${RED}✗ Aplicação: Não instalada${NC}"
    fi
    
    echo -e "\n${BLUE}=== INFORMAÇÕES ÚTEIS ===${NC}"
    echo -e "Domínio: https://$DOMAIN"
    echo -e "Diretório da aplicação: $APP_DIR"
    echo -e "Logs do Nginx: /var/log/nginx/"
    echo -e "Logs do PM2: /var/log/pm2/"
    echo -e "Configuração do Nginx: $NGINX_SITES_AVAILABLE/$APP_NAME"
}

# Função principal
main() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "    FusiON - Instalação Automatizada"
    echo "=========================================="
    echo -e "${NC}"
    
    # Verificar se está rodando como root
    if [ "$EUID" -ne 0 ]; then
        error "Este script deve ser executado como root"
    fi
    
    # Verificar se é Ubuntu 22.04
    if ! grep -q "Ubuntu 22.04" /etc/os-release; then
        warning "Este script foi testado no Ubuntu 22.04. Continuando mesmo assim..."
    fi
    
    log "Iniciando instalação do FusiON..."
    
    # Executar etapas de instalação
    install_system_dependencies
    setup_firewall
    install_nodejs
    install_pm2
    setup_application
    setup_nginx
    setup_ssl
    setup_environment
    start_application
    
    # Verificar status final
    check_status
    
    echo -e "\n${GREEN}=========================================="
    echo "    INSTALAÇÃO CONCLUÍDA COM SUCESSO!"
    echo "=========================================="
    echo -e "${NC}"
    
    echo -e "${YELLOW}Próximos passos:${NC}"
    echo "1. Acesse https://$DOMAIN para verificar se está funcionando"
    echo "2. Configure suas credenciais do Supabase no arquivo .env.production"
    echo "3. Faça upload dos arquivos do projeto para $APP_DIR se ainda não fez"
    echo "4. Execute 'npm run build' para fazer o build da aplicação"
    echo "5. Reinicie o PM2 com 'pm2 restart $APP_NAME'"
    
    echo -e "\n${BLUE}Comandos úteis:${NC}"
    echo "- Ver logs: pm2 logs $APP_NAME"
    echo "- Reiniciar: pm2 restart $APP_NAME"
    echo "- Status: pm2 status"
    echo "- Logs do Nginx: tail -f /var/log/nginx/$APP_NAME.error.log"
}

# Executar função principal
main "$@"

