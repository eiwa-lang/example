IMAGE ?= leodouglas/eiwa-ide:v0.0.110-2
NS ?= vscode
AUTH_USER ?= admin

.PHONY: image auth apply deploy restart reset-password add-user reset-user-password

# Rode uma vez (ou a cada mudança no Dockerfile) antes de make deploy.
image:
	docker buildx build --platform linux/amd64 -t $(IMAGE) --push .

# Cria o Secret só se ainda não existir e imprime a senha gerada uma única vez.
auth:
	@kubectl get ns $(NS) >/dev/null 2>&1 || kubectl create namespace $(NS)
	@kubectl -n $(NS) get secret vscode-auth >/dev/null 2>&1 && echo "secret vscode-auth já existe" || { \
	  pass=$$(openssl rand -hex 16); \
	  kubectl -n $(NS) create secret generic vscode-auth \
	    --from-literal=users="$(AUTH_USER):$$(openssl passwd -apr1 "$$pass")" >/dev/null; \
	  echo "usuario: $(AUTH_USER)"; \
	  echo "senha:   $$pass"; \
	}

apply:
	kubectl apply -f vscode.yaml

deploy: auth apply
	kubectl -n $(NS) rollout status deployment/vscode --timeout=180s

restart:
	kubectl -n $(NS) rollout restart deployment/vscode
	kubectl -n $(NS) rollout status deployment/vscode --timeout=180s

reset-password:
	@pass=$$(openssl rand -hex 16); \
	kubectl -n $(NS) create secret generic vscode-auth \
	  --from-literal=users="$(AUTH_USER):$$(openssl passwd -apr1 "$$pass")" \
	  --dry-run=client -o yaml | kubectl apply -f - >/dev/null; \
	echo "usuario: $(AUTH_USER)"; \
	echo "senha:   $$pass"

# Ex.: make add-user USER=alice
add-user:
	./add-user.sh $(USER)

# Ex.: make reset-user-password USER=alice
reset-user-password:
	./add-user.sh --reset $(USER)
