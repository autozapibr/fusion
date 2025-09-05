#!/bin/bash

# =============================================================================
# FusiON - Script de Monitoramento
# =============================================================================
# Este script monitora a saúde da aplicação FusiON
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
DOMAIN="agente.autozapi.com"
APP_DIR="/var/www/fusion"
LOG_DIR="/var/log/pm2"
NGINX_LOG_DIR="/var/log/nginx"

log() {
    echo -e "${GREEN}[$(date +'%Y-%m-%d %H:%M:%S')] $1${NC}"
}

error() {
    echo -e "${RED}[ERROR] $1${NC}"
}

warning() {
    echo -e "${YELLOW}[WARNING] $1${NC}"
}

info() {
    echo -e "${BLUE}[INFO] $1${NC}"
}

# Função para verificar status do PM2
check_pm2_status() {
    echo -e "\n${BLUE}=== STATUS DO PM2 ===${NC}"
    
    if command -v pm2 >/dev/null 2>&1; then
        pm2 status
        echo ""
        
        # Verificar se a aplicação está rodando
        if pm2 list | grep -q "$APP_NAME.*online"; then
            echo -e "${GREEN}✓ Aplicação $APP_NAME está rodando${NC}"
        else
            echo -e "${RED}✗ Aplicação $APP_NAME não está rodando${NC}"
            return 1
        fi
    else
        echo -e "${RED}✗ PM2 não está instalado${NC}"
        return 1
    fi
}

# Função para verificar status do Nginx
check_nginx_status() {
    echo -e "\n${BLUE}=== STATUS DO NGINX ===${NC}"
    
    if systemctl is-active --quiet nginx; then
        echo -e "${GREEN}✓ Nginx está ativo${NC}"
        
        # Testar configuração
        if nginx -t >/dev/null 2>&1; then
            echo -e "${GREEN}✓ Configuração do Nginx está válida${NC}"
        else
            echo -e "${RED}✗ Configuração do Nginx tem erros${NC}"
            nginx -t
            return 1
        fi
    else
        echo -e "${RED}✗ Nginx não está ativo${NC}"
        return 1
    fi
}

# Função para verificar conectividade
check_connectivity() {
    echo -e "\n${BLUE}=== TESTE DE CONECTIVIDADE ===${NC}"
    
    # Testar HTTP
    local http_status=$(curl -s -o /dev/null -w "%{http_code}" http://$DOMAIN 2>/dev/null || echo "000")
    if [ "$http_status" = "301" ] || [ "$http_status" = "302" ]; then
        echo -e "${GREEN}✓ HTTP redirecionando corretamente (status: $http_status)${NC}"
    else
        echo -e "${RED}✗ HTTP não está funcionando (status: $http_status)${NC}"
    fi
    
    # Testar HTTPS
    local https_status=$(curl -s -o /dev/null -w "%{http_code}" https://$DOMAIN 2>/dev/null || echo "000")
    if [ "$https_status" = "200" ]; then
        echo -e "${GREEN}✓ HTTPS funcionando corretamente (status: $https_status)${NC}"
    else
        echo -e "${RED}✗ HTTPS não está funcionando (status: $https_status)${NC}"
    fi
    
    # Testar tempo de resposta
    local response_time=$(curl -s -o /dev/null -w "%{time_total}" https://$DOMAIN 2>/dev/null || echo "0")
    if (( $(echo "$response_time < 5.0" | bc -l) )); then
        echo -e "${GREEN}✓ Tempo de resposta aceitável (${response_time}s)${NC}"
    else
        echo -e "${YELLOW}⚠ Tempo de resposta lento (${response_time}s)${NC}"
    fi
}

# Função para verificar SSL
check_ssl() {
    echo -e "\n${BLUE}=== STATUS DO SSL ===${NC}"
    
    if [ -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
        echo -e "${GREEN}✓ Certificado SSL encontrado${NC}"
        
        # Verificar validade do certificado
        local cert_expiry=$(openssl x509 -enddate -noout -in /etc/letsencrypt/live/$DOMAIN/fullchain.pem | cut -d= -f2)
        local cert_expiry_epoch=$(date -d "$cert_expiry" +%s)
        local current_epoch=$(date +%s)
        local days_until_expiry=$(( (cert_expiry_epoch - current_epoch) / 86400 ))
        
        if [ $days_until_expiry -gt 30 ]; then
            echo -e "${GREEN}✓ Certificado válido por mais $days_until_expiry dias${NC}"
        elif [ $days_until_expiry -gt 7 ]; then
            echo -e "${YELLOW}⚠ Certificado expira em $days_until_expiry dias${NC}"
        else
            echo -e "${RED}✗ Certificado expira em $days_until_expiry dias${NC}"
        fi
    else
        echo -e "${RED}✗ Certificado SSL não encontrado${NC}"
    fi
}

# Função para verificar uso de recursos
check_resources() {
    echo -e "\n${BLUE}=== USO DE RECURSOS ===${NC}"
    
    # CPU
    local cpu_usage=$(top -bn1 | grep "Cpu(s)" | awk '{print $2}' | cut -d'%' -f1)
    echo -e "CPU: ${cpu_usage}%"
    
    # Memória
    local mem_info=$(free -m | awk 'NR==2{printf "%.1f%%", $3*100/$2}')
    echo -e "Memória: $mem_info"
    
    # Disco
    local disk_usage=$(df -h / | awk 'NR==2{print $5}')
    echo -e "Disco: $disk_usage"
    
    # Verificar se há problemas
    if (( $(echo "$cpu_usage > 80" | bc -l) )); then
        echo -e "${YELLOW}⚠ Uso de CPU alto${NC}"
    fi
    
    if (( $(echo "${mem_info%\%} > 80" | bc -l) )); then
        echo -e "${YELLOW}⚠ Uso de memória alto${NC}"
    fi
}

# Função para verificar logs de erro
check_error_logs() {
    echo -e "\n${BLUE}=== VERIFICAÇÃO DE LOGS ===${NC}"
    
    # Logs do PM2
    if [ -f "$LOG_DIR/$APP_NAME-error.log" ]; then
        local pm2_errors=$(tail -n 10 "$LOG_DIR/$APP_NAME-error.log" | grep -i error | wc -l)
        if [ $pm2_errors -gt 0 ]; then
            echo -e "${YELLOW}⚠ $pm2_errors erros recentes no PM2${NC}"
            echo "Últimos erros:"
            tail -n 5 "$LOG_DIR/$APP_NAME-error.log" | grep -i error
        else
            echo -e "${GREEN}✓ Nenhum erro recente no PM2${NC}"
        fi
    fi
    
    # Logs do Nginx
    if [ -f "$NGINX_LOG_DIR/$APP_NAME.error.log" ]; then
        local nginx_errors=$(tail -n 50 "$NGINX_LOG_DIR/$APP_NAME.error.log" | grep -i error | wc -l)
        if [ $nginx_errors -gt 0 ]; then
            echo -e "${YELLOW}⚠ $nginx_errors erros recentes no Nginx${NC}"
            echo "Últimos erros:"
            tail -n 5 "$NGINX_LOG_DIR/$APP_NAME.error.log" | grep -i error
        else
            echo -e "${GREEN}✓ Nenhum erro recente no Nginx${NC}"
        fi
    fi
}

# Função para verificar arquivos da aplicação
check_application_files() {
    echo -e "\n${BLUE}=== ARQUIVOS DA APLICAÇÃO ===${NC}"
    
    # Verificar se os arquivos principais existem
    local required_files=(
        "$APP_DIR/package.json"
        "$APP_DIR/dist/index.html"
        "$APP_DIR/.env.production"
    )
    
    for file in "${required_files[@]}"; do
        if [ -f "$file" ]; then
            echo -e "${GREEN}✓ $(basename $file)${NC}"
        else
            echo -e "${RED}✗ $(basename $file) não encontrado${NC}"
        fi
    done
    
    # Verificar tamanho do build
    if [ -d "$APP_DIR/dist" ]; then
        local build_size=$(du -sh "$APP_DIR/dist" | cut -f1)
        echo -e "Tamanho do build: $build_size"
    fi
}

# Função para gerar relatório
generate_report() {
    echo -e "\n${BLUE}=== RELATÓRIO DE SAÚDE ===${NC}"
    
    local issues=0
    
    # Verificar PM2
    if ! pm2 list | grep -q "$APP_NAME.*online"; then
        ((issues++))
    fi
    
    # Verificar Nginx
    if ! systemctl is-active --quiet nginx; then
        ((issues++))
    fi
    
    # Verificar HTTPS
    local https_status=$(curl -s -o /dev/null -w "%{http_code}" https://$DOMAIN 2>/dev/null || echo "000")
    if [ "$https_status" != "200" ]; then
        ((issues++))
    fi
    
    # Verificar SSL
    if [ ! -f "/etc/letsencrypt/live/$DOMAIN/fullchain.pem" ]; then
        ((issues++))
    fi
    
    if [ $issues -eq 0 ]; then
        echo -e "${GREEN}✓ Sistema funcionando perfeitamente${NC}"
    elif [ $issues -le 2 ]; then
        echo -e "${YELLOW}⚠ Sistema com problemas menores ($issues issues)${NC}"
    else
        echo -e "${RED}✗ Sistema com problemas críticos ($issues issues)${NC}"
    fi
}

# Função para mostrar logs em tempo real
show_live_logs() {
    echo -e "\n${BLUE}=== LOGS EM TEMPO REAL ===${NC}"
    echo "Pressione Ctrl+C para sair"
    
    pm2 logs $APP_NAME --lines 0
}

# Função principal
main() {
    echo -e "${BLUE}"
    echo "=========================================="
    echo "    FusiON - Monitor de Saúde"
    echo "=========================================="
    echo -e "${NC}"
    
    # Verificar se está rodando como root
    if [ "$EUID" -ne 0 ]; then
        error "Este script deve ser executado como root"
    fi
    
    # Menu de opções
    while true; do
        echo -e "\n${BLUE}=== MENU DE MONITORAMENTO ===${NC}"
        echo "1. Verificar status completo"
        echo "2. Verificar PM2"
        echo "3. Verificar Nginx"
        echo "4. Verificar conectividade"
        echo "5. Verificar SSL"
        echo "6. Verificar recursos"
        echo "7. Verificar logs de erro"
        echo "8. Verificar arquivos da aplicação"
        echo "9. Gerar relatório de saúde"
        echo "10. Ver logs em tempo real"
        echo "11. Sair"
        
        read -p "Escolha uma opção (1-11): " choice
        
        case $choice in
            1)
                check_pm2_status
                check_nginx_status
                check_connectivity
                check_ssl
                check_resources
                check_error_logs
                check_application_files
                generate_report
                ;;
            2)
                check_pm2_status
                ;;
            3)
                check_nginx_status
                ;;
            4)
                check_connectivity
                ;;
            5)
                check_ssl
                ;;
            6)
                check_resources
                ;;
            7)
                check_error_logs
                ;;
            8)
                check_application_files
                ;;
            9)
                generate_report
                ;;
            10)
                show_live_logs
                ;;
            11)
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

