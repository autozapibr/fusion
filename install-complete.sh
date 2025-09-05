#!/bin/bash

# =============================================================================
# FusiON - Instalação Completa Automatizada
# =============================================================================
# Este script executa toda a instalação do FusiON de forma automatizada
# =============================================================================

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações
DOMAIN="agente.autozapi.com"
APP_NAME="fusion"
APP_DIR="/var/www/$APP_NAME"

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

# Função para verificar se está rodando como root
check_root() {
    if [ "$EUID" -ne 0 ]; then
        error "Este script deve ser executado como root"
    fi
}

# Função para verificar sistema operacional
check_os() {
    if ! grep -q "Ubuntu 22.04" /etc/os-release; then
        warning "Este script foi testado no Ubuntu 22.04. Continuando mesmo assim..."
    fi
}

# Função para instalar dependências do sistema
install_system_dependencies() {
    log "Atualizando sistema e instalando dependências..."
    
    apt-get update -y
    apt-get upgrade -y
    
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
        vim \
        bc
    
    log "Dependências do sistema instaladas com sucesso"
}

# Função para instalar Node.js
install_nodejs() {
    log "Instalando Node.js 20.x..."
    
    if command -v node >/dev/null 2>&1; then
        NODE_VERSION=$(node --version | cut -d'v' -f2 | cut -d'.' -f1)
        if [ "$NODE_VERSION" -ge 20 ]; then
            info "Node.js já está instalado (versão $(node --version))"
            return 0
        fi
    fi
    
    curl -fsSL https://deb.nodesource.com/setup_20.x | sudo -E bash -
    apt-get install -y nodejs
    
    if command -v node >/dev/null 2>&1 && command -v npm >/dev/null 2>&1; then
        log "Node.js $(node --version) e npm $(npm --version) instalados com sucesso"
    else
        error "Falha na instalação do Node.js"
    fi
}

# Função para instalar PM2
install_pm2() {
    log "Instalando PM2..."
    
    if command -v pm2 >/dev/null 2>&1; then
        info "PM2 já está instalado"
        return 0
    fi
    
    npm install -g pm2
    pm2 startup systemd -u root --hp /root
    pm2 save
    
    log "PM2 instalado e configurado com sucesso"
}

# Função para configurar firewall
setup_firewall() {
    log "Configurando firewall (UFW)..."
    
    ufw --force reset
    ufw default deny incoming
    ufw default allow outgoing
    ufw allow ssh
    ufw allow 80/tcp
    ufw allow 443/tcp
    ufw --force enable
    
    log "Firewall configurado com sucesso"
}

# Função para criar estrutura de diretórios
create_directories() {
    log "Criando estrutura de diretórios..."
    
    mkdir -p $APP_DIR
    mkdir -p /var/log/pm2
    mkdir -p /var/cache/nginx
    
    chown -R www-data:www-data $APP_DIR
    chmod -R 755 $APP_DIR
    
    log "Estrutura de diretórios criada"
}

# Função para configurar Nginx
setup_nginx() {
    log "Configurando Nginx..."
    
    # Remover configuração padrão
    rm -f /etc/nginx/sites-enabled/default
    
    # Criar configuração para o FusiON
    cat > /etc/nginx/sites-available/$APP_NAME << 'EOF'
server {
    listen 80;
    server_name agente.autozapi.com;
    return 301 https://$server_name$request_uri;
}

server {
    listen 443 ssl http2;
    server_name agente.autozapi.com;
    
    # SSL será configurado pelo Certbot
    # ssl_certificate /etc/letsencrypt/live/agente.autozapi.com/fullchain.pem;
    # ssl_certificate_key /etc/letsencrypt/live/agente.autozapi.com/privkey.pem;
    
    # Security Headers
    add_header X-Frame-Options "SAMEORIGIN" always;
    add_header X-XSS-Protection "1; mode=block" always;
    add_header X-Content-Type-Options "nosniff" always;
    add_header Referrer-Policy "no-referrer-when-downgrade" always;
    add_header Content-Security-Policy "default-src 'self' http: https: data: blob: 'unsafe-inline'" always;
    
    # Gzip Compression
    gzip on;
    gzip_vary on;
    gzip_min_length 1024;
    gzip_proxied expired no-cache no-store private must-revalidate auth;
    gzip_types text/plain text/css text/xml text/javascript application/x-javascript application/xml+rss application/javascript;
    
    # Root directory
    root /var/www/fusion/dist;
    index index.html;
    
    # SPA Configuration
    location / {
        try_files $uri $uri/ /index.html;
        
        # Cache para assets estáticos
        location ~* \.(js|css|png|jpg|jpeg|gif|ico|svg|woff|woff2|ttf|eot)$ {
            expires 1y;
            add_header Cache-Control "public, immutable";
        }
    }
    
    # Health check
    location /health {
        access_log off;
        return 200 "healthy\n";
        add_header Content-Type text/plain;
    }
    
    # Deny access to hidden files
    location ~ /\. {
        deny all;
        access_log off;
        log_not_found off;
    }
    
    # Logs
    access_log /var/log/nginx/fusion.access.log;
    error_log /var/log/nginx/fusion.error.log;
}
EOF
    
    # Habilitar site
    ln -sf /etc/nginx/sites-available/$APP_NAME /etc/nginx/sites-enabled/
    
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
    sed -i "s/# ssl_certificate/ssl_certificate/g" /etc/nginx/sites-available/$APP_NAME
    sed -i "s/# ssl_certificate_key/ssl_certificate_key/g" /etc/nginx/sites-available/$APP_NAME
    
    # Adicionar configurações SSL adicionais
    cat >> /etc/nginx/sites-available/$APP_NAME << 'EOF'
    
    # SSL Security
    ssl_protocols TLSv1.2 TLSv1.3;
    ssl_ciphers ECDHE-RSA-AES256-GCM-SHA512:DHE-RSA-AES256-GCM-SHA512:ECDHE-RSA-AES256-GCM-SHA384:DHE-RSA-AES256-GCM-SHA384:ECDHE-RSA-AES256-SHA384;
    ssl_prefer_server_ciphers off;
    ssl_session_cache shared:SSL:10m;
    ssl_session_timeout 10m;
    ssl_session_tickets off;
    
    # HSTS
    add_header Strict-Transport-Security "max-age=31536000; includeSubDomains" always;
EOF
    
    # Testar configuração
    nginx -t
    
    # Iniciar Nginx
    systemctl start nginx
    
    # Configurar renovação automática
    (crontab -l 2>/dev/null; echo "0 12 * * * /usr/bin/certbot renew --quiet") | crontab -
    
    log "SSL configurado com sucesso"
}

# Função para criar arquivo de configuração do PM2
create_pm2_config() {
    log "Criando configuração do PM2..."
    
    cat > $APP_DIR/ecosystem.config.js << 'EOF'
module.exports = {
  apps: [{
    name: 'fusion',
    script: 'npm',
    args: 'run preview',
    cwd: '/var/www/fusion',
    instances: 1,
    autorestart: true,
    watch: false,
    max_memory_restart: '1G',
    env: {
      NODE_ENV: 'production',
      PORT: 3000
    },
    error_file: '/var/log/pm2/fusion-error.log',
    out_file: '/var/log/pm2/fusion-out.log',
    log_file: '/var/log/pm2/fusion-combined.log',
    time: true,
    log_date_format: 'YYYY-MM-DD HH:mm:ss Z',
    merge_logs: true,
    max_restarts: 10,
    min_uptime: '10s',
    restart_delay: 4000,
    kill_timeout: 5000,
    listen_timeout: 3000,
    shutdown_with_message: true
  }]
};
EOF
    
    log "Configuração do PM2 criada"
}

# Função para criar arquivo de ambiente
create_env_file() {
    log "Criando arquivo de ambiente..."
    
    cat > $APP_DIR/.env.production << 'EOF'
# Configurações de Produção
NODE_ENV=production
VITE_APP_TITLE=FusiON
VITE_APP_DESCRIPTION=Editor Visual de Fluxos de Trabalho para Agentes de IA

# Supabase (configure com suas credenciais)
VITE_SUPABASE_URL=your_supabase_url_here
VITE_SUPABASE_ANON_KEY=your_supabase_anon_key_here
EOF
    
    log "Arquivo de ambiente criado"
}

# Função para criar script de monitoramento
create_monitoring_script() {
    log "Criando script de monitoramento..."
    
    cat > /usr/local/bin/monitor-fusion << 'EOF'
#!/bin/bash
# Script de monitoramento do FusiON

# Verificar PM2
if pm2 list | grep -q "fusion.*online"; then
    echo "✓ PM2: Aplicação rodando"
else
    echo "✗ PM2: Aplicação não está rodando"
fi

# Verificar Nginx
if systemctl is-active --quiet nginx; then
    echo "✓ Nginx: Ativo"
else
    echo "✗ Nginx: Inativo"
fi

# Verificar SSL
if [ -f "/etc/letsencrypt/live/agente.autozapi.com/fullchain.pem" ]; then
    echo "✓ SSL: Configurado"
else
    echo "✗ SSL: Não configurado"
fi

# Verificar conectividade
if curl -s -o /dev/null -w "%{http_code}" https://agente.autozapi.com | grep -q "200"; then
    echo "✓ Site: Acessível"
else
    echo "✗ Site: Não acessível"
fi
EOF
    
    chmod +x /usr/local/bin/monitor-fusion
    
    log "Script de monitoramento criado"
}

# Função para mostrar instruções finais
show_final_instructions() {
    echo -e "\n${GREEN}=========================================="
    echo "    INSTALAÇÃO CONCLUÍDA COM SUCESSO!"
    echo "=========================================="
    echo -e "${NC}"
    
    echo -e "${YELLOW}Próximos passos:${NC}"
    echo "1. Faça upload dos arquivos do projeto para $APP_DIR"
    echo "2. Configure as credenciais do Supabase no arquivo .env.production"
    echo "3. Execute 'npm install' e 'npm run build' na pasta do projeto"
    echo "4. Inicie a aplicação com 'pm2 start ecosystem.config.js'"
    
    echo -e "\n${BLUE}Comandos úteis:${NC}"
    echo "- Monitorar: monitor-fusion"
    echo "- Logs: pm2 logs fusion"
    echo "- Reiniciar: pm2 restart fusion"
    echo "- Status: pm2 status"
    
    echo -e "\n${BLUE}Arquivos importantes:${NC}"
    echo "- Aplicação: $APP_DIR"
    echo "- Configuração Nginx: /etc/nginx/sites-available/$APP_NAME"
    echo "- Logs PM2: /var/log/pm2/"
    echo "- Logs Nginx: /var/log/nginx/"
    
    echo -e "\n${BLUE}Domínio: https://$DOMAIN${NC}"
}

# Função principal
main() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "    FusiON - Instalação Completa"
    echo "=========================================="
    echo -e "${NC}"
    
    check_root
    check_os
    
    log "Iniciando instalação completa do FusiON..."
    
    # Executar todas as etapas
    install_system_dependencies
    install_nodejs
    install_pm2
    setup_firewall
    create_directories
    setup_nginx
    setup_ssl
    create_pm2_config
    create_env_file
    create_monitoring_script
    
    # Mostrar instruções finais
    show_final_instructions
    
    log "Instalação base concluída! Agora faça upload dos arquivos do projeto."
}

# Executar função principal
main "$@"

