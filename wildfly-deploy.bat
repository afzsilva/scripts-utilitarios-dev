@echo off
REM Script para deploy automático no WildFly - Windows
REM Autor: Gerado para projeto Maven + WildFly

setlocal EnableDelayedExpansion

REM Configurações (ajuste conforme necessário)
set "PROJETO_DIR=%cd%"
set "TARGET_DIR=%PROJETO_DIR%\target"
set "WILDFLY_DEPLOY_DIR=C:\wildfly\standalone\deployments"

REM Cores para output (funciona no Windows 10+)
for /F %%a in ('echo prompt $E ^| cmd') do set "ESC=%%a"
set "RED=%ESC%[31m"
set "GREEN=%ESC%[32m"
set "YELLOW=%ESC%[33m"
set "BLUE=%ESC%[34m"
set "NC=%ESC%[0m"

echo %BLUE%=== Script de Deploy WildFly - Windows ===%NC%
echo Diretório do projeto: %PROJETO_DIR%
echo Diretório target: %TARGET_DIR%
echo Diretório WildFly: %WILDFLY_DEPLOY_DIR%
echo.

REM Verifica se está no diretório correto do projeto
if not exist "pom.xml" (
    echo %RED%ERRO: Arquivo pom.xml não encontrado!%NC%
    echo Certifique-se de estar no diretório raiz do projeto Maven.
    pause
    exit /b 1
)

REM Verifica se o diretório target existe
if not exist "%TARGET_DIR%" (
    echo %YELLOW%Diretório target não encontrado.%NC%
    echo %RED%Execute 'mvn clean package' primeiro!%NC%
    pause
    exit /b 1
)

REM Verifica se o diretório do WildFly existe
if not exist "%WILDFLY_DEPLOY_DIR%" (
    echo %RED%ERRO: Diretório do WildFly não encontrado!%NC%
    echo Verifique se o WildFly está instalado em: %WILDFLY_DEPLOY_DIR%
    echo Ou ajuste a variável WILDFLY_DEPLOY_DIR no script
    pause
    exit /b 1
)

REM Encontra arquivos WAR/JAR no diretório target
echo %BLUE%Procurando arquivos para deploy...%NC%

set "DEPLOY_FILE="
REM Procura por arquivos WAR primeiro
for %%f in ("%TARGET_DIR%\*.war") do (
    set "DEPLOY_FILE=%%f"
    echo %GREEN%Encontrado arquivo WAR: %%~nxf%NC%
    goto :found
)

REM Se não encontrou WAR, procura por JAR (exceto original)
for %%f in ("%TARGET_DIR%\*.jar") do (
    set "filename=%%~nxf"
    echo !filename! | findstr /i "original" >nul
    if errorlevel 1 (
        set "DEPLOY_FILE=%%f"
        echo %GREEN%Encontrado arquivo JAR: %%~nxf%NC%
        goto :found
    )
)

REM Se não encontrou nenhum arquivo
echo %RED%ERRO: Nenhum arquivo WAR ou JAR encontrado no diretório target!%NC%
echo Execute 'mvn clean package' primeiro.
pause
exit /b 1

:found
REM Remove deployments anteriores (opcional)
for %%f in ("%DEPLOY_FILE%") do set "FILENAME=%%~nxf"

if exist "%WILDFLY_DEPLOY_DIR%\%FILENAME%" (
    echo %YELLOW%Removendo deployment anterior...%NC%
    del /f /q "%WILDFLY_DEPLOY_DIR%\%FILENAME%" 2>nul
    del /f /q "%WILDFLY_DEPLOY_DIR%\%FILENAME%.deployed" 2>nul
    del /f /q "%WILDFLY_DEPLOY_DIR%\%FILENAME%.failed" 2>nul
    del /f /q "%WILDFLY_DEPLOY_DIR%\%FILENAME%.isdeploying" 2>nul
)

REM Copia o arquivo para o diretório de deployment
echo %BLUE%Copiando arquivo para WildFly...%NC%
copy "%DEPLOY_FILE%" "%WILDFLY_DEPLOY_DIR%\" >nul

if errorlevel 1 (
    echo %RED%ERRO: Falha ao copiar arquivo!%NC%
    echo Verifique se o WildFly está parado ou as permissões do diretório.
    pause
    exit /b 1
) else (
    echo %GREEN%✓ Deploy realizado com sucesso!%NC%
    echo Arquivo copiado: %FILENAME%
    echo Destino: %WILDFLY_DEPLOY_DIR%\%FILENAME%
    
    REM Aguarda alguns segundos e verifica o status do deployment
    echo %BLUE%Aguardando deployment...%NC%
    timeout /t 3 /nobreak >nul
    
    if exist "%WILDFLY_DEPLOY_DIR%\%FILENAME%.deployed" (
        echo %GREEN%✓ Aplicação deployada com sucesso!%NC%
    ) else if exist "%WILDFLY_DEPLOY_DIR%\%FILENAME%.failed" (
        echo %RED%✗ Falha no deployment!%NC%
        echo Verifique os logs do WildFly para mais detalhes.
    ) else (
        echo %YELLOW%⏳ Deployment em andamento...%NC%
        echo Verifique o console do WildFly para acompanhar o progresso.
    )
)

echo.
echo %BLUE%=== Deploy finalizado ===%NC%
pause