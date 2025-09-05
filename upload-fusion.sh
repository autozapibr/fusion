#!/bin/bash

# =============================================================================
# FusiON - Script de Upload para VPS
# =============================================================================
# Este script facilita o upload dos arquivos do projeto para a VPS
# =============================================================================

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configurações
VPS_IP="31.97.166.18"
VPS_USER="root"
VPS_PASSWORD="4ut0Z@pVPS123"
APP_DIR="/var/www/fusion"
LOCAL_PROJECT_DIR=""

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

# Função para detectar diretório do projeto
detect_project_dir() {
    # Verificar se estamos no diretório do projeto
    if [ -f "package.json" ] && [ -f "src/App.tsx" ]; then
        LOCAL_PROJECT_DIR=$(pwd)
        log "Diretório do projeto detectado: $LOCAL_PROJECT_DIR"
        return 0
    fi
    
    # Procurar pelo diretório do projeto
    local search_dirs=(
        "."
        ".."
        "../FusiON"
        "~/FusiON"
        "/c/Github/FusiON"
        "/Users/*/FusiON"
        "/home/*/FusiON"
    )
    
    for dir in "${search_dirs[@]}"; do
        if [ -d "$dir" ] && [ -f "$dir/package.json" ] && [ -f "$dir/src/App.tsx" ]; then
            LOCAL_PROJECT_DIR=$(realpath "$dir")
            log "Diretório do projeto encontrado: $LOCAL_PROJECT_DIR"
            return 0
        fi
    done
    
    return 1
}

# Função para instalar sshpass se necessário
install_sshpass() {
    if ! command -v sshpass &> /dev/null; then
        log "Instalando sshpass..."
        
        if [[ "$OSTYPE" == "darwin"* ]]; then
            # macOS
            if command -v brew &> /dev/null; then
                brew install hudochenkov/sshpass/sshpass
            else
                error "Homebrew não encontrado. Instale o sshpass manualmente ou use chaves SSH."
            fi
        elif [[ "$OSTYPE" == "linux-gnu"* ]]; then
            # Linux
            if command -v apt-get &> /dev/null; then
                sudo apt-get update && sudo apt-get install -y sshpass
            elif command -v yum &> /dev/null; then
                sudo yum install -y sshpass
            elif command -v dnf &> /dev/null; then
                sudo dnf install -y sshpass
            else
                error "Gerenciador de pacotes não suportado. Instale o sshpass manualmente."
            fi
        else
            error "Sistema operacional não suportado. Instale o sshpass manualmente."
        fi
    fi
}

# Função para testar conectividade
test_connection() {
    log "Testando conectividade com a VPS..."
    
    if sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "echo 'Conexão OK'" 2>/dev/null; then
        log "Conexão com a VPS estabelecida com sucesso"
        return 0
    else
        error "Não foi possível conectar à VPS. Verifique as credenciais e conectividade."
    fi
}

# Função para fazer backup na VPS
backup_vps() {
    log "Fazendo backup dos arquivos existentes na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        if [ -d '$APP_DIR' ] && [ \"\$(ls -A $APP_DIR)\" ]; then
            backup_dir='${APP_DIR}_backup_\$(date +%Y%m%d_%H%M%S)'
            cp -r '$APP_DIR' \"\$backup_dir\"
            echo 'Backup criado em: '\$backup_dir
        else
            echo 'Nenhum arquivo existente para backup'
        fi
    "
}

# Função para fazer upload via rsync
upload_with_rsync() {
    log "Fazendo upload dos arquivos via rsync..."
    
    # Excluir arquivos desnecessários
    local exclude_file=$(mktemp)
    cat > "$exclude_file" << EOF
node_modules/
.git/
dist/
build/
.env
.env.local
.env.development.local
.env.test.local
.env.production.local
*.log
.DS_Store
Thumbs.db
.vscode/
.idea/
*.swp
*.swo
*~
EOF
    
    # Fazer upload
    sshpass -p "$VPS_PASSWORD" rsync -avz --progress \
        --exclude-from="$exclude_file" \
        --delete \
        "$LOCAL_PROJECT_DIR/" \
        "$VPS_USER@$VPS_IP:$APP_DIR/"
    
    # Limpar arquivo temporário
    rm "$exclude_file"
    
    log "Upload concluído com sucesso"
}

# Função para fazer upload via scp
upload_with_scp() {
    log "Fazendo upload dos arquivos via scp..."
    
    # Criar diretório na VPS se não existir
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "mkdir -p $APP_DIR"
    
    # Fazer upload dos arquivos principais
    local files_to_upload=(
        "package.json"
        "package-lock.json"
        "vite.config.ts"
        "tsconfig.json"
        "tsconfig.app.json"
        "tsconfig.node.json"
        "tailwind.config.ts"
        "postcss.config.js"
        "components.json"
        "index.html"
        "README.md"
    )
    
    for file in "${files_to_upload[@]}"; do
        if [ -f "$LOCAL_PROJECT_DIR/$file" ]; then
            log "Enviando $file..."
            sshpass -p "$VPS_PASSWORD" scp -o StrictHostKeyChecking=no \
                "$LOCAL_PROJECT_DIR/$file" \
                "$VPS_USER@$VPS_IP:$APP_DIR/"
        fi
    done
    
    # Fazer upload das pastas
    local dirs_to_upload=(
        "src"
        "public"
        "supabase"
    )
    
    for dir in "${dirs_to_upload[@]}"; do
        if [ -d "$LOCAL_PROJECT_DIR/$dir" ]; then
            log "Enviando pasta $dir..."
            sshpass -p "$VPS_PASSWORD" scp -r -o StrictHostKeyChecking=no \
                "$LOCAL_PROJECT_DIR/$dir" \
                "$VPS_USER@$VPS_IP:$APP_DIR/"
        fi
    done
    
    log "Upload concluído com sucesso"
}

# Função para configurar permissões na VPS
fix_permissions() {
    log "Configurando permissões na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        chown -R www-data:www-data $APP_DIR
        chmod -R 755 $APP_DIR
        echo 'Permissões configuradas'
    "
}

# Função para instalar dependências na VPS
install_dependencies() {
    log "Instalando dependências na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        cd $APP_DIR
        npm install
        echo 'Dependências instaladas'
    "
}

# Função para fazer build na VPS
build_application() {
    log "Fazendo build da aplicação na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        cd $APP_DIR
        npm run build
        echo 'Build concluído'
    "
}

# Função para reiniciar serviços na VPS
restart_services() {
    log "Reiniciando serviços na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        pm2 restart fusion
        systemctl reload nginx
        echo 'Serviços reiniciados'
    "
}

# Função para verificar status na VPS
check_status() {
    log "Verificando status na VPS..."
    
    sshpass -p "$VPS_PASSWORD" ssh -o StrictHostKeyChecking=no "$VPS_USER@$VPS_IP" "
        echo '=== STATUS DO PM2 ==='
        pm2 status
        echo ''
        echo '=== STATUS DO NGINX ==='
        systemctl is-active nginx
        echo ''
        echo '=== TESTE DE CONECTIVIDADE ==='
        curl -s -o /dev/null -w '%{http_code}' https://agente.autozapi.com
        echo ''
    "
}

# Função principal
main() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "    FusiON - Upload para VPS"
    echo "=========================================="
    echo -e "${NC}"
    
    # Detectar diretório do projeto
    if ! detect_project_dir; then
        error "Diretório do projeto FusiON não encontrado. Execute este script a partir do diretório do projeto."
    fi
    
    # Instalar sshpass se necessário
    install_sshpass
    
    # Testar conectividade
    test_connection
    
    # Menu de opções
    while true; do
        echo -e "\n${BLUE}=== MENU DE UPLOAD ===${NC}"
        echo "1. Fazer backup na VPS"
        echo "2. Upload via rsync (recomendado)"
        echo "3. Upload via scp"
        echo "4. Configurar permissões"
        echo "5. Instalar dependências"
        echo "6. Fazer build"
        echo "7. Reiniciar serviços"
        echo "8. Verificar status"
        echo "9. Upload completo (todas as etapas)"
        echo "10. Sair"
        
        read -p "Escolha uma opção (1-10): " choice
        
        case $choice in
            1)
                backup_vps
                ;;
            2)
                upload_with_rsync
                ;;
            3)
                upload_with_scp
                ;;
            4)
                fix_permissions
                ;;
            5)
                install_dependencies
                ;;
            6)
                build_application
                ;;
            7)
                restart_services
                ;;
            8)
                check_status
                ;;
            9)
                log "Executando upload completo..."
                backup_vps
                upload_with_rsync
                fix_permissions
                install_dependencies
                build_application
                restart_services
                check_status
                log "Upload completo finalizado!"
                ;;
            10)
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

