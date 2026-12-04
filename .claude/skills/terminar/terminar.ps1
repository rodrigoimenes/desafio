# Encerra a prova do Bloco 3 (Windows, PowerShell 5.1 ou 7):
#   0. confere que as anotações finais do candidato estão no DECISOES.md
#   1. registra o encerramento em ENCERRAMENTO.md
#   2. faz o commit final e o push
#   3. confere que o GitHub recebeu o último commit
#   4. remove o login do GitHub deste notebook
#   5. fecha o Claude Code
#
# Se algo falhar até o passo 3, para ali: nada é desconectado e o candidato chama um avaliador.
# Ensaio, sem desconectar nem fechar nada:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/terminar/terminar.ps1 -Teste

param([switch]$Teste)

$ErrorActionPreference = 'Continue'
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding $false } catch {}

function Falha([string]$mensagem) {
    Write-Output ""
    Write-Output "ERRO: $mensagem"
    Write-Output "Nada foi desconectado. Levante a mão e chame um avaliador."
    exit 1
}

$raiz = git rev-parse --show-toplevel 2>$null
if ($LASTEXITCODE -ne 0 -or -not $raiz) { Falha "esta pasta não é um repositório git." }
Set-Location -LiteralPath $raiz

$url = git remote get-url origin 2>$null
if ($LASTEXITCODE -ne 0 -or -not $url) { Falha "o repositório não está ligado ao GitHub (remoto 'origin')." }
$ramo = git branch --show-current
if (-not $ramo) { Falha "o repositório não está em nenhum branch." }

# 0. As anotações finais precisam estar no DECISOES.md antes de qualquer envio
$decisoes = Join-Path $raiz 'DECISOES.md'
if (-not (Test-Path -LiteralPath $decisoes)) { Falha "não encontrei o DECISOES.md. Rode /terminar de novo para registrar as anotações finais." }
$linhas = @(Get-Content -LiteralPath $decisoes -Encoding UTF8)
if (-not ($linhas | Where-Object { $_ -match '^## Anotações finais' })) { Falha "o DECISOES.md não tem as anotações finais. Rode /terminar de novo." }
foreach ($rotulo in @('O que ficou pronto:', 'O que ficou de fora:', 'O que eu não confio no resultado:')) {
    $marca = "**$rotulo**"
    $linha = $linhas | Where-Object { $_.Contains($marca) } | Select-Object -Last 1
    $texto = ''
    if ($linha) { $texto = $linha.Substring($linha.IndexOf($marca) + $marca.Length).Trim() }
    if (-not $texto) { Falha "falta a resposta de `"$rotulo`" no DECISOES.md. Rode /terminar de novo." }
}

# Sem nome no git, o commit falha. Usa o nome do notebook só neste repositório e registra isso.
$identidade = 'configurada pelo candidato'
if (-not (git config user.email) -or -not (git config user.name)) {
    git config user.name "Candidato $env:COMPUTERNAME"
    git config user.email ("candidato@" + $env:COMPUTERNAME.ToLower() + ".local")
    $identidade = 'não estava configurada; o script usou o nome do notebook'
}

# 1. Registro de encerramento
$pendentes = @(git status --porcelain).Count
$commits = git rev-list --count HEAD 2>$null
if ($LASTEXITCODE -ne 0) { $commits = 0 }
$prompts = @(Get-ChildItem -LiteralPath (Join-Path $raiz 'prompts') -Recurse -File -ErrorAction SilentlyContinue).Count
$registro = @(
    '# Encerramento',
    '',
    "- Encerrado em: $(Get-Date -Format 'dd/MM/yyyy HH:mm:ss zzz')",
    "- Notebook: $env:COMPUTERNAME",
    "- Usuário do Windows: $env:USERNAME",
    "- Autor no git: $(git config user.name) ($identidade)",
    "- Branch: $ramo",
    "- Commits antes do encerramento: $commits",
    "- Arquivos não commitados no encerramento: $pendentes",
    "- Prompts registrados em prompts/: $prompts arquivo(s)",
    ''
) -join "`n"
[System.IO.File]::WriteAllText((Join-Path $raiz 'ENCERRAMENTO.md'), $registro, (New-Object System.Text.UTF8Encoding $false))

# 2. Commit final e push
git add -A
if ($LASTEXITCODE -ne 0) { Falha "não consegui adicionar os arquivos ao commit." }
git commit -q -m "Encerra a prova"
if ($LASTEXITCODE -ne 0) { Falha "não consegui fazer o commit final." }

$enviado = $false
foreach ($tentativa in 1..3) {
    git push -u origin $ramo
    if ($LASTEXITCODE -eq 0) { $enviado = $true; break }
    Write-Output "O push falhou (tentativa $tentativa de 3)."
    if ($tentativa -lt 3) { Start-Sleep -Seconds ($tentativa * 2) }
}
if (-not $enviado) { Falha "o push para o GitHub não funcionou." }

# 3. Confere que o GitHub tem exatamente o último commit
$localSha = git rev-parse HEAD
$remotoSha = ((git ls-remote origin "refs/heads/$ramo") -split "`t")[0]
if ($localSha -ne $remotoSha) { Falha "o GitHub não mostra o último commit ($localSha)." }

Write-Output ""
Write-Output "Tudo enviado. Último commit no GitHub: $($localSha.Substring(0, 7))"
Write-Output "Confira no navegador: $($url -replace '\.git$', '')"

if ($Teste) {
    Write-Output "Modo de teste: o login do GitHub e o Claude Code foram mantidos."
    exit 0
}

# 4. Remove o login do GitHub, só nos notebooks da empresa (os que têm a configuração gerenciada instalada).
#    No notebook do próprio candidato, o login dele continua.
if (Test-Path -LiteralPath 'C:\Program Files\ClaudeCode\managed-settings.json') {
    # Token gravado no endereço do remoto (https://usuario:token@github.com/...)
    if ($url -match '^https://[^/@]+@') {
        git remote set-url origin ($url -replace '^https://[^/@]+@', 'https://')
    }
    # Credencial guardada pelo Git Credential Manager
    "protocol=https`nhost=github.com`n" | git credential reject 2>$null
    # Sobras no Gerenciador de Credenciais do Windows
    $destinos = cmdkey /list | Select-String -Pattern '(?:target=|:\s+)(\S*github\S*)' | ForEach-Object { $_.Matches[0].Groups[1].Value }
    foreach ($destino in ($destinos | Select-Object -Unique)) { cmdkey "/delete:$destino" | Out-Null }
    # Login do GitHub CLI, se ele estiver instalado
    if (Get-Command gh -ErrorAction SilentlyContinue) {
        gh auth logout --hostname github.com 2>$null | Out-Null
    }
    Write-Output "Login do GitHub removido deste notebook."
} else {
    Write-Output "Notebook próprio: o seu login do GitHub foi mantido."
}

# 5. Fecha o Claude Code: procura o processo do Claude acima deste script
$alvo = $null
$atual = Get-CimInstance Win32_Process -Filter "ProcessId=$PID"
for ($i = 0; $i -lt 15 -and $atual; $i++) {
    $pai = Get-CimInstance Win32_Process -Filter "ProcessId=$($atual.ParentProcessId)"
    if (-not $pai) { break }
    if ($pai.Name -ieq 'claude.exe' -or ($pai.Name -ieq 'node.exe' -and $pai.CommandLine -match 'claude-code')) {
        $alvo = $pai.ProcessId
        break
    }
    $atual = $pai
}

Write-Output ""
Write-Output "Prova encerrada. Obrigado!"
if ($alvo) {
    Write-Output "O Claude Code vai fechar em alguns segundos."
    Start-Process -WindowStyle Hidden -FilePath 'powershell.exe' -ArgumentList "-NoProfile -Command Start-Sleep -Seconds 3; Stop-Process -Id $alvo -Force"
} else {
    Write-Output "Digite /exit para fechar o Claude Code."
}
exit 0
