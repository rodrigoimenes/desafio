#!/usr/bin/env bash
# Encerra a prova do Bloco 3 (macOS e Linux):
#   0. confere que as anotações finais do candidato estão no DECISOES.md
#   1. registra o encerramento em ENCERRAMENTO.md
#   2. faz o commit final e o push
#   3. confere que o GitHub recebeu o último commit
#   4. remove o login do GitHub, só nos notebooks da empresa
#   5. fecha o Claude Code
#
# Se algo falhar até o passo 3, para ali: nada é desconectado e o candidato chama um avaliador.
# Ensaio, sem desconectar nem fechar nada: bash .claude/skills/terminar/terminar.sh --teste

set -u
TESTE=0
[ "${1:-}" = "--teste" ] && TESTE=1

falha() {
  echo
  echo "ERRO: $1"
  echo "Nada foi desconectado. Levante a mão e chame um avaliador."
  exit 1
}

raiz=$(git rev-parse --show-toplevel 2>/dev/null) || falha "esta pasta não é um repositório git."
cd "$raiz" || falha "não consegui entrar na pasta do repositório."

url=$(git remote get-url origin 2>/dev/null) || falha "o repositório não está ligado ao GitHub (remoto 'origin')."
ramo=$(git branch --show-current)
[ -n "$ramo" ] || falha "o repositório não está em nenhum branch."

# 0. As anotações finais precisam estar no DECISOES.md antes de qualquer envio
[ -f DECISOES.md ] || falha "não encontrei o DECISOES.md. Rode /terminar de novo para registrar as anotações finais."
grep -q '^## Anotações finais' DECISOES.md || falha "o DECISOES.md não tem as anotações finais. Rode /terminar de novo."
for rotulo in "O que ficou pronto:" "O que ficou de fora:" "O que eu não confio no resultado:"; do
  linha=$(grep -F "**$rotulo**" DECISOES.md | tail -1)
  texto=${linha#*"**$rotulo**"}
  texto=$(printf '%s' "$texto" | tr -d '[:space:]')
  [ -n "$texto" ] || falha "falta a resposta de \"$rotulo\" no DECISOES.md. Rode /terminar de novo."
done

# Sem nome no git, o commit falha. Usa o nome do notebook só neste repositório e registra isso.
identidade="configurada pelo candidato"
if [ -z "$(git config user.email || true)" ] || [ -z "$(git config user.name || true)" ]; then
  git config user.name "Candidato $(hostname)"
  git config user.email "candidato@$(hostname).local"
  identidade="não estava configurada; o script usou o nome do notebook"
fi

# 1. Registro de encerramento
pendentes=$(git status --porcelain | wc -l | tr -d ' ')
{
  echo "# Encerramento"
  echo
  echo "- Encerrado em: $(date '+%d/%m/%Y %H:%M:%S %z')"
  echo "- Notebook: $(hostname)"
  echo "- Autor no git: $(git config user.name) ($identidade)"
  echo "- Branch: $ramo"
  echo "- Commits antes do encerramento: $(git rev-list --count HEAD 2>/dev/null || echo 0)"
  echo "- Arquivos não commitados no encerramento: $pendentes"
  echo "- Prompts registrados em prompts/: $(find prompts -type f 2>/dev/null | wc -l | tr -d ' ') arquivo(s)"
} > ENCERRAMENTO.md

# 2. Commit final e push
git add -A || falha "não consegui adicionar os arquivos ao commit."
git commit -q -m "Encerra a prova" || falha "não consegui fazer o commit final."

enviado=0
for tentativa in 1 2 3; do
  if git push -u origin "$ramo"; then enviado=1; break; fi
  echo "O push falhou (tentativa $tentativa de 3)."
  [ "$tentativa" -lt 3 ] && sleep $((tentativa * 2))
done
[ "$enviado" = 1 ] || falha "o push para o GitHub não funcionou."

# 3. Confere que o GitHub tem exatamente o último commit
local_sha=$(git rev-parse HEAD)
remoto_sha=$(git ls-remote origin "refs/heads/$ramo" | cut -f1)
[ "$local_sha" = "$remoto_sha" ] || falha "o GitHub não mostra o último commit ($local_sha)."

echo
echo "Tudo enviado. Último commit no GitHub: ${local_sha:0:7}"
echo "Confira no navegador: ${url%.git}"

if [ "$TESTE" = 1 ]; then
  echo "Modo de teste: o login do GitHub e o Claude Code foram mantidos."
  exit 0
fi

# 4. Remove o login do GitHub, só nos notebooks da empresa (os que têm a configuração gerenciada instalada).
#    No notebook do próprio candidato, o login dele continua.
if [ -f "/Library/Application Support/ClaudeCode/managed-settings.json" ] || [ -f /etc/claude-code/managed-settings.json ]; then
  case "$url" in
    https://*@*) git remote set-url origin "https://${url#https://*@}" ;;
  esac
  printf 'protocol=https\nhost=github.com\n\n' | git credential reject 2>/dev/null
  if command -v gh >/dev/null 2>&1; then
    gh auth logout --hostname github.com </dev/null >/dev/null 2>&1
  fi
  echo "Login do GitHub removido deste notebook."
else
  echo "Notebook próprio: o seu login do GitHub foi mantido."
fi

# 5. Fecha o Claude Code: procura o processo do Claude acima deste script
alvo=""
pid=$$
while [ -n "$pid" ] && [ "$pid" -gt 1 ]; do
  pid=$(ps -o ppid= -p "$pid" 2>/dev/null | tr -d ' ')
  [ -n "$pid" ] || break
  nome=$(basename "$(ps -o comm= -p "$pid" 2>/dev/null)")
  args=$(ps -o args= -p "$pid" 2>/dev/null)
  if [ "$nome" = "claude" ]; then alvo=$pid; break; fi
  case "$nome:$args" in
    node:*@anthropic-ai/claude-code*) alvo=$pid; break ;;
  esac
done

echo
echo "Prova encerrada. Obrigado!"
if [ -n "$alvo" ]; then
  echo "O Claude Code vai fechar em alguns segundos."
  nohup sh -c "sleep 3; kill -TERM $alvo" >/dev/null 2>&1 &
else
  echo "Digite /exit para fechar o Claude Code."
fi
exit 0
