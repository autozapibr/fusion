#!/bin/bash

# =============================================================================
# FusiON - Script de Configuração Pós-Instalação
# =============================================================================
# Este script ajuda na configuração final após a instalação
# =============================================================================

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações
APP_NAME="fusion"
APP_DIR="/var/www/$APP_NAME"
DOMAIN="agente.autozapi.com"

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

# Função para fazer upload dos arquivos
upload_files() {
    log "Preparando para upload dos arquivos..."
    
    if [ ! -d "$APP_DIR" ]; then
        error "Diretório da aplicação não encontrado. Execute primeiro o agentes.sh"
    fi
    
    echo -e "${YELLOW}Para fazer upload dos arquivos, você tem algumas opções:${NC}"
    echo "1. Usar SCP/SFTP para enviar os arquivos"
    echo "2. Usar rsync para sincronizar"
    echo "3. Clonar do repositório Git"
    
    echo -e "\n${BLUE}Opção 1 - SCP (do seu computador local):${NC}"
    echo "scp -r /caminho/para/FusiON/* root@31.97.166.18:$APP_DIR/"
    
    echo -e "\n${BLUE}Opção 2 - Rsync (do seu computador local):${NC}"
    echo "rsync -avz --progress /caminho/para/FusiON/ root@31.97.166.18:$APP_DIR/"
    
    echo -e "\n${BLUE}Opção 3 - Git Clone:${NC}"
    echo "cd $APP_DIR && git clone https://github.com/seu-usuario/FusiON.git ."
    
    read -p "Pressione Enter quando terminar o upload dos arquivos..."
}

# Função para configurar Supabase
configure_supabase() {
    log "Configurando Supabase..."
    
    echo -e "${YELLOW}Você precisa configurar as credenciais do Supabase:${NC}"
    echo "1. Acesse https://supabase.com"
    echo "2. Crie um novo projeto ou use um existente"
    echo "3. Vá em Settings > API"
    echo "4. Copie a URL e a chave anônima"
    
    read -p "Digite a URL do Supabase: " SUPABASE_URL
    read -p "Digite a chave anônima do Supabase: " SUPABASE_ANON_KEY
    
    # Atualizar arquivo .env.production
    sed -i "s/your_supabase_url_here/$SUPABASE_URL/g" $APP_DIR/.env.production
    sed -i "s/your_supabase_anon_key_here/$SUPABASE_ANON_KEY/g" $APP_DIR/.env.production
    
    log "Credenciais do Supabase configuradas"
}

# Função para fazer build da aplicação
build_application() {
    log "Fazendo build da aplicação..."
    
    cd $APP_DIR
    
    if [ ! -f "package.json" ]; then
        error "package.json não encontrado. Certifique-se de que os arquivos foram enviados corretamente."
    fi
    
    # Instalar dependências
    npm install
    
    # Fazer build
    npm run build
    
    # Verificar se o build foi bem-sucedido
    if [ -d "dist" ]; then
        log "Build concluído com sucesso"
    else
        error "Falha no build da aplicação"
    fi
}

# Função para configurar permissões
fix_permissions() {
    log "Configurando permissões..."
    
    chown -R www-data:www-data $APP_DIR
    chmod -R 755 $APP_DIR
    
    log "Permissões configuradas"
}

# Função para reiniciar serviços
restart_services() {
    log "Reiniciando serviços..."
    
    # Reiniciar PM2
    pm2 restart $APP_NAME
    
    # Recarregar Nginx
    systemctl reload nginx
    
    log "Serviços reiniciados"
}

# Função para verificar funcionamento
check_application() {
    log "Verificando funcionamento da aplicação..."
    
    # Verificar se o PM2 está rodando
    if pm2 list | grep -q $APP_NAME; then
        echo -e "${GREEN}✓ PM2: Aplicação rodando${NC}"
    else
        echo -e "${RED}✗ PM2: Aplicação não está rodando${NC}"
    fi
    
    # Verificar se o Nginx está funcionando
    if systemctl is-active --quiet nginx; then
        echo -e "${GREEN}✓ Nginx: Ativo${NC}"
    else
        echo -e "${RED}✗ Nginx: Inativo${NC}"
    fi
    
    # Testar conectividade
    if curl -s -o /dev/null -w "%{http_code}" https://$DOMAIN | grep -q "200"; then
        echo -e "${GREEN}✓ Site: Acessível${NC}"
    else
        echo -e "${RED}✗ Site: Não acessível${NC}"
    fi
    
    echo -e "\n${BLUE}Acesse: https://$DOMAIN${NC}"
}

# Função para mostrar logs
show_logs() {
    echo -e "${BLUE}=== LOGS DA APLICAÇÃO ===${NC}"
    pm2 logs $APP_NAME --lines 20
    
    echo -e "\n${BLUE}=== LOGS DO NGINX ===${NC}"
    tail -n 20 /var/log/nginx/$APP_NAME.error.log
}

# Função principal
main() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "    FusiON - Configuração Pós-Instalação"
    echo "=========================================="
    echo -e "${NC}"
    
    # Verificar se está rodando como root
    if [ "$EUID" -ne 0 ]; then
        error "Este script deve ser executado como root"
    fi
    
    echo -e "${YELLOW}Este script irá ajudar na configuração final do FusiON.${NC}"
    echo "Certifique-se de que já executou o agentes.sh primeiro."
    
    read -p "Continuar? (y/N): " -n 1 -r
    echo
    if [[ ! $REPLY =~ ^[Yy]$ ]]; then
        exit 1
    fi
    
    # Menu de opções
    while true; do
        echo -e "\n${BLUE}=== MENU DE CONFIGURAÇÃO ===${NC}"
        echo "1. Fazer upload dos arquivos"
        echo "2. Configurar Supabase"
        echo "3. Fazer build da aplicação"
        echo "4. Configurar permissões"
        echo "5. Reiniciar serviços"
        echo "6. Verificar funcionamento"
        echo "7. Mostrar logs"
        echo "8. Sair"
        
        read -p "Escolha uma opção (1-8): " choice
        
        case $choice in
            1)
                upload_files
                ;;
            2)
                configure_supabase
                ;;
            3)
                build_application
                ;;
            4)
                fix_permissions
                ;;
            5)
                restart_services
                ;;
            6)
                check_application
                ;;
            7)
                show_logs
                ;;
            8)
                log "Saindo..."
                break
                ;;
            *)
                warning "Opção inválida"
                ;;
        esac
    done
}

# Executar função principal
main "$@"

