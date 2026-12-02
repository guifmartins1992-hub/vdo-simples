@echo off
setlocal EnableExtensions
title Veest - Virtual Meet Stream

set "APP_DIR=%LOCALAPPDATA%\Veest"

echo.
echo  =====================================
echo       VEEST - VIRTUAL MEET STREAM
echo  =====================================
echo.

REM Sempre baixa a branch testes; nao usa main.
echo [1/4] Baixando a versao de testes do Veest...
powershell -NoProfile -ExecutionPolicy Bypass -Command "$ErrorActionPreference='Stop'; $base=Join-Path $env:LOCALAPPDATA 'Veest'; $zip=Join-Path $env:TEMP 'veest-testes.zip'; $tmp=Join-Path $env:TEMP ('veest-testes-'+[guid]::NewGuid().ToString()); New-Item -ItemType Directory -Force -Path $tmp | Out-Null; Invoke-WebRequest 'https://github.com/guifmartins1992-hub/vdo-simples/archive/refs/heads/testes.zip' -OutFile $zip; Expand-Archive -LiteralPath $zip -DestinationPath $tmp -Force; $server=Get-ChildItem -LiteralPath $tmp -Filter 'server.js' -File -Recurse | Select-Object -First 1; if($null -eq $server){throw 'O arquivo server.js nao apareceu no ZIP baixado'}; $source=$server.Directory.FullName; New-Item -ItemType Directory -Force -Path $base | Out-Null; Get-ChildItem -LiteralPath $source -Force | ForEach-Object { Copy-Item -LiteralPath $_.FullName -Destination $base -Recurse -Force }; Remove-Item $zip -Force; Remove-Item $tmp -Recurse -Force; if(!(Test-Path (Join-Path $base 'server.js'))){throw 'Falha ao copiar server.js para a pasta local'}"
if errorlevel 1 (
    echo.
    echo ERRO: Nao foi possivel baixar os arquivos de testes do Veest.
    echo Confira sua internet e tente novamente.
    pause
    exit /b 1
)

if not exist "%APP_DIR%\server.js" (
    echo ERRO: server.js ainda nao foi encontrado em "%APP_DIR%".
    pause
    exit /b 1
)

:CHECK_NODE
where node >nul 2>nul
if errorlevel 1 (
    echo Node.js nao encontrado. Instale a versao 20 ou superior:
    echo https://nodejs.org/
    pause
    exit /b 1
)
where npm >nul 2>nul
if errorlevel 1 (
    echo npm nao encontrado. Reinstale o Node.js:
    echo https://nodejs.org/
    pause
    exit /b 1
)

if not exist "%APP_DIR%\node_modules\express" (
    echo [2/4] Instalando dependencias...
    pushd "%APP_DIR%"
    call npm install
    if errorlevel 1 (
        popd
        echo ERRO ao instalar dependencias.
        pause
        exit /b 1
    )
    popd
) else (
    echo [2/4] Dependencias ja instaladas.
)

where cloudflared >nul 2>nul
if errorlevel 1 (
    echo [3/4] Instalando Cloudflare Tunnel...
    where winget >nul 2>nul
    if errorlevel 1 (
        echo Instale o Cloudflare Tunnel:
        echo https://developers.cloudflare.com/cloudflare-one/connections/connect-networks/downloads/
        pause
        exit /b 1
    )
    winget install --id Cloudflare.cloudflared -e --accept-package-agreements --accept-source-agreements
    set "PATH=%PATH%;%LOCALAPPDATA%\Microsoft\WinGet\Links"
    where cloudflared >nul 2>nul
    if errorlevel 1 (
        echo Feche e abra o iniciador novamente para reconhecer o Cloudflare Tunnel.
        pause
        exit /b 1
    )
) else (
    echo [3/4] Cloudflare Tunnel encontrado.
)

echo [4/4] Iniciando Veest e criando link publico...
start "Veest - Servidor" cmd /k "cd /d ""%APP_DIR%"" && npm start"
timeout /t 3 /nobreak >nul
start "Veest - Link publico" cmd /k "cloudflared tunnel --url http://localhost:3000"

echo.
echo Mantenha as duas janelas abertas durante a sessao.
echo O link publico aparecera na janela do Cloudflare Tunnel.
echo.
pause
