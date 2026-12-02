# IDE de teste — vscode.eiwa.dev

openvscode-server + toolchain `eiwac/eiwa:v0.0.110`, em um namespace próprio
(`vscode`). A imagem já inclui a extensão `eiwa-lang.eiwa-lang` (instalada em
`/opt/eiwa-extensions`) e o `eiwa-lsp` está no `PATH`. O workspace persistente é
o PVC `vscode-workspace` (5 Gi), montado em `/workspace`. Acesso com BasicAuth
(`admin` + senha gerada) via Traefik.

```sh
make image          # builda e publica leodouglas/eiwa-ide:v0.0.110-1
make deploy         # cria Secret na primeira vez, aplica e aguarda o rollout
make restart        # após publicar uma imagem nova
make reset-password # gera outra senha e imprime uma vez
```

O `make deploy` só imprime a senha quando o Secret `vscode-auth` ainda não
existe. O `imagePullPolicy` é `Always`, então `make image && make restart` já
atualiza o pod.

## Vários usuários

Cada usuário ganha um pod, um PVC de 5 Gi, credenciais BasicAuth próprias e um
namespace `vscode-<usuario>`. O acesso fica em
`https://vscode.eiwa.dev/<usuario>/` (o `admin` continua na raiz).

```sh
make add-user USER=alice
make reset-user-password USER=alice
```

O `add-user` imprime a senha só na primeira vez (ou no `--reset`). Os pods não
se enxergam: a NetworkPolicy de cada namespace bloqueia o tráfego para os
serviços do cluster. O `/workspace` persiste; settings/extensões do VS Code
ficam em `emptyDir` e são perdidas no restart do pod. A extensão `eiwa-lang` é
pré-instalada na imagem em `/opt/eiwa-extensions`, fora do `emptyDir`.

