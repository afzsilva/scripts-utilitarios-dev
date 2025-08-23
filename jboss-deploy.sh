#!/bin/bash

# Script para deploy automático no WildFly local
# Autor: Gerado para projeto Maven + WildFly

# Configurações (ajuste conforme necessário)
# No IntelliJ, o working directory geralmente já é a raiz do projeto
PROJETO_DIR="$(pwd)"
TARGET_DIR="$PROJETO_DIR/target"

# Verifica se foi passado o caminho do WildFly como parâmetro
if [ -n "$1" ]; then
    WILDFLY_DEPLOY_DIR="$1"
else
    WILDFLY_DEPLOY_DIR="/opt/jboss/wildfly/standalone/deployments"
    echo -e "${YELLOW}Usando diretório padrão do WildFly: $WILDFLY_DEPLOY_DIR${NC}"
    echo -e "${BLUE}Dica: Use './deploy-wildfly.sh /caminho/para/wildfly/deployments' para customizar${NC}"
fi

# Para debug no IntelliJ
echo "Working Directory: $(pwd)"

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo -e "${BLUE}=== Script de Deploy WildFly ===${NC}"
echo "Diretório do projeto: $PROJETO_DIR"
echo "Diretório target: $TARGET_DIR"
echo "Diretório WildFly: $WILDFLY_DEPLOY_DIR"

# Mostra como usar o script
if [ -z "$1" ]; then
    echo -e "${YELLOW}Uso: $0 [caminho-wildfly-deployments]${NC}"
    echo -e "${YELLOW}Exemplo: $0 /opt/wildfly/standalone/deployments${NC}"
fi
echo ""

# Verifica se está no diretório correto do projeto
if [ ! -f "pom.xml" ]; then
    echo -e "${RED}ERRO: Arquivo pom.xml não encontrado!${NC}"
    echo "Certifique-se de estar no diretório raiz do projeto Maven."
    exit 1
fi

# Verifica se o diretório target existe
if [ ! -d "$TARGET_DIR" ]; then
    echo -e "${YELLOW}Diretório target não encontrado.${NC}"
    echo -e "${RED}Execute 'mvn clean package' primeiro!${NC}"
    exit 1
fi

# Verifica se o diretório do WildFly existe
if [ ! -d "$WILDFLY_DEPLOY_DIR" ]; then
    echo -e "${RED}ERRO: Diretório do WildFly não encontrado!${NC}"
    echo "Verifique se o WildFly está instalado em: $WILDFLY_DEPLOY_DIR"
    exit 1
fi

# Encontra arquivos WAR/JAR no diretório target
echo -e "${BLUE}Procurando arquivos para deploy...${NC}"
WAR_FILES=($(find "$TARGET_DIR" -name "*.war" -type f))
JAR_FILES=($(find "$TARGET_DIR" -name "*.jar" -type f | grep -v "original"))

# Determina qual arquivo fazer deploy
DEPLOY_FILE=""
if [ ${#WAR_FILES[@]} -gt 0 ]; then
    DEPLOY_FILE="${WAR_FILES[0]}"
    echo -e "${GREEN}Encontrado arquivo WAR: $(basename "$DEPLOY_FILE")${NC}"
elif [ ${#JAR_FILES[@]} -gt 0 ]; then
    DEPLOY_FILE="${JAR_FILES[0]}"
    echo -e "${GREEN}Encontrado arquivo JAR: $(basename "$DEPLOY_FILE")${NC}"
else
    echo -e "${RED}ERRO: Nenhum arquivo WAR ou JAR encontrado no diretório target!${NC}"
    echo "Execute 'mvn clean package' primeiro."
    exit 1
fi

# Remove deployments anteriores (opcional)
FILENAME=$(basename "$DEPLOY_FILE")
if [ -f "$WILDFLY_DEPLOY_DIR/$FILENAME" ]; then
    echo -e "${YELLOW}Removendo deployment anterior...${NC}"
    rm -f "$WILDFLY_DEPLOY_DIR/$FILENAME"
    rm -f "$WILDFLY_DEPLOY_DIR/$FILENAME.deployed"
    rm -f "$WILDFLY_DEPLOY_DIR/$FILENAME.failed"
    rm -f "$WILDFLY_DEPLOY_DIR/$FILENAME.isdeploying"
fi

# Copia o arquivo para o diretório de deployment
echo -e "${BLUE}Copiando arquivo para WildFly...${NC}"

# Tenta copiar sem sudo primeiro (caso o usuário tenha permissão)
cp "$DEPLOY_FILE" "$WILDFLY_DEPLOY_DIR/" 2>/dev/null

# Se falhou, tenta com sudo
if [ $? -ne 0 ]; then
    echo -e "${YELLOW}Permissão negada. Tentando com sudo...${NC}"
    sudo cp "$DEPLOY_FILE" "$WILDFLY_DEPLOY_DIR/"
fi

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Deploy realizado com sucesso!${NC}"
    echo "Arquivo copiado: $FILENAME"
    echo "Destino: $WILDFLY_DEPLOY_DIR/$FILENAME"
    
    # Aguarda alguns segundos e verifica o status do deployment
    echo -e "${BLUE}Aguardando deployment...${NC}"
    sleep 3
    
    if [ -f "$WILDFLY_DEPLOY_DIR/$FILENAME.deployed" ]; then
        echo -e "${GREEN}✓ Aplicação deployada com sucesso!${NC}"
    elif [ -f "$WILDFLY_DEPLOY_DIR/$FILENAME.failed" ]; then
        echo -e "${RED}✗ Falha no deployment!${NC}"
        echo "Verifique os logs do WildFly para mais detalhes."
    else
        echo -e "${YELLOW}⏳ Deployment em andamento...${NC}"
        echo "Verifique o console do WildFly para acompanhar o progresso."
    fi
else
    echo -e "${RED}ERRO: Falha ao copiar arquivo!${NC}"
    echo "Verifique as permissões do diretório WildFly."
    exit 1
fi

echo ""
echo -e "${BLUE}=== Deploy finalizado ===${NC}"