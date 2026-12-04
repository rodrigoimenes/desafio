---
name: terminar
description: Encerra a prova do Bloco 3. Registra as anotações finais do candidato no DECISOES.md, para os processos abertos, faz o commit final, envia tudo para o GitHub e confere se chegou, remove o login do GitHub nos notebooks da empresa e fecha o Claude Code. Só roda quando o próprio candidato digita /terminar.
disable-model-invocation: true
allowed-tools: Bash(powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/terminar/terminar.ps1) Bash(bash .claude/skills/terminar/terminar.sh)
---

# Terminar a prova

O candidato digitou `/terminar`. O objetivo é garantir três coisas antes de fechar: as anotações finais
dele estão escritas, tudo está no GitHub e nada fica aberto neste notebook. Siga os passos na ordem, sem pular.

## 1. Anotações finais, nas palavras do candidato

Mande esta mensagem, exatamente assim, e espere a resposta:

> Vou encerrar a sua prova. Antes, responda em uma mensagem só, com as suas palavras:
>
> 1. O que ficou pronto?
> 2. O que ficou de fora?
> 3. O que você não confia no resultado?

Quando ele responder, acrescente ao fim do `DECISOES.md`, na raiz do repositório (crie o arquivo se não existir),
este bloco, com a data e a hora de agora:

```markdown
## Anotações finais (DD/MM/AAAA HH:MM)

**O que ficou pronto:** <resposta 1>

**O que ficou de fora:** <resposta 2>

**O que eu não confio no resultado:** <resposta 3>
```

Regras deste passo:

- Cada resposta começa na mesma linha do seu rótulo. Se tiver mais de uma linha, continue nas linhas de baixo.
- Copie as respostas como ele escreveu. Não corrija, não resuma, não complete e não melhore o texto.
- Se ele deixar alguma em branco, pergunte de novo só aquela, uma vez. Se ele continuar sem responder,
  escreva `(sem resposta)`.
- Não altere nenhuma outra parte do `DECISOES.md` nem qualquer outro arquivo.

## 2. Pare o que está rodando

Se você iniciou servidores, watchers ou outros processos em segundo plano nesta sessão, pare todos eles agora.

## 3. Envie e feche

Na raiz do repositório, rode uma única vez o comando do sistema deste notebook.

No Windows:

```bash
powershell -NoProfile -ExecutionPolicy Bypass -File .claude/skills/terminar/terminar.ps1
```

No macOS ou no Linux:

```bash
bash .claude/skills/terminar/terminar.sh
```

Mostre ao candidato a saída do script, sem resumir.

- Se terminar com `ERRO`, mostre a mensagem e diga para ele levantar a mão e chamar um avaliador.
  Não tente consertar o git: nada de `push --force`, `reset`, `rebase` ou apagar arquivos.
- Se der certo, não rode mais nada. O script fecha o Claude Code sozinho em alguns segundos.
