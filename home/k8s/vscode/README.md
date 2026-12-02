# IDE de teste — vscode.eiwa.dev

openvscode-server + toolchain `eiwac/eiwa:v0.0.110`, em um namespace próprio
(`vscode`). O workspace persistente é o PVC `vscode-workspace` (5 Gi), montado em
`/workspace`. Acesso com BasicAuth (`admin` + senha gerada) via Traefik.

```sh
make image          # builda e publica leodouglas/eiwa-ide:v0.0.110-1
make deploy         # cria Secret na primeira vez, aplica e aguarda o rollout
make restart        # após publicar uma imagem nova
make reset-password # gera outra senha e imprime uma vez
```

O `make deploy` só imprime a senha quando o Secret `vscode-auth` ainda não
existe. O `imagePullPolicy` é `Always`, então `make image && make restart` já
atualiza o pod.
