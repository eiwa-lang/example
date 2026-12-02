#!/usr/bin/env bash
# Cria (ou atualiza) um usuário do IDE em vscode.eiwa.dev/<usuario>.
# Uso: ./add-user.sh [--reset] <usuario>
# --reset gera uma nova senha; sem ele, a senha existente é mantida.
set -euo pipefail

usage() {
  echo "uso: $0 [--reset] <usuario>" >&2
  echo "  usuario: minusculas, numeros e hifen (ex.: alice)" >&2
  exit 1
}

reset=0
if [ "${1:-}" = "--reset" ]; then
  reset=1
  shift
fi
user="${1:-}"
[[ "$user" =~ ^[a-z][a-z0-9-]{1,30}$ ]] || usage
[ "$user" != "admin" ] || { echo "admin e reservado para o workspace raiz" >&2; exit 1; }

ns="vscode-$user"
image="${IMAGE:-leodouglas/eiwa-ide:v0.0.110-2}"

kubectl get namespace "$ns" >/dev/null 2>&1 || kubectl create namespace "$ns"
kubectl label namespace "$ns" \
  app.kubernetes.io/part-of=eiwa-vscode \
  eiwa.dev/vscode-user="$user" --overwrite >/dev/null

if [ "$reset" -eq 1 ] || ! kubectl -n "$ns" get secret auth >/dev/null 2>&1; then
  pass="$(openssl rand -hex 16)"
  kubectl -n "$ns" create secret generic auth \
    --from-literal=users="$user:$(openssl passwd -apr1 "$pass")" \
    --dry-run=client -o yaml | kubectl apply -f - >/dev/null
  echo "usuario: $user"
  echo "senha:   $pass"
  echo "url:     https://vscode.eiwa.dev/$user/"
else
  echo "usuario: $user (secret auth ja existe; senha mantida)"
fi

kubectl apply -f - <<EOF
apiVersion: v1
kind: PersistentVolumeClaim
metadata:
  name: workspace
  namespace: $ns
spec:
  accessModes: [ReadWriteOnce]
  storageClassName: local-path
  resources:
    requests:
      storage: 5Gi
---
apiVersion: apps/v1
kind: Deployment
metadata:
  name: vscode
  namespace: $ns
spec:
  replicas: 1
  revisionHistoryLimit: 1
  strategy:
    type: Recreate
  selector:
    matchLabels:
      app: vscode
  template:
    metadata:
      labels:
        app: vscode
        user: $user
    spec:
      securityContext:
        runAsNonRoot: true
        runAsUser: 1000
        runAsGroup: 1000
        fsGroup: 1000
        seccompProfile:
          type: RuntimeDefault
      containers:
        - name: vscode
          image: $image
          imagePullPolicy: Always
          args:
            - --host
            - 0.0.0.0
            - --port
            - "3000"
            - --server-base-path
            - /$user
            - --without-connection-token
            - --disable-telemetry
            - --extensions-dir
            - /opt/eiwa-extensions
            - --default-folder
            - /workspace
          ports:
            - containerPort: 3000
          volumeMounts:
            - name: workspace
              mountPath: /workspace
            - name: home
              mountPath: /home/dev
          resources:
            requests:
              cpu: 100m
              memory: 256Mi
            limits:
              cpu: "1"
              memory: 1Gi
          startupProbe:
            tcpSocket:
              port: 3000
            periodSeconds: 2
            failureThreshold: 30
          readinessProbe:
            tcpSocket:
              port: 3000
            periodSeconds: 10
          livenessProbe:
            tcpSocket:
              port: 3000
            periodSeconds: 20
            failureThreshold: 3
          securityContext:
            allowPrivilegeEscalation: false
            capabilities:
              drop: ["ALL"]
      volumes:
        - name: workspace
          persistentVolumeClaim:
            claimName: workspace
        - name: home
          emptyDir: {}
---
apiVersion: v1
kind: Service
metadata:
  name: vscode
  namespace: $ns
spec:
  selector:
    app: vscode
  ports:
    - port: 3000
      targetPort: 3000
---
apiVersion: traefik.io/v1alpha1
kind: Middleware
metadata:
  name: auth
  namespace: $ns
spec:
  basicAuth:
    secret: auth
---
apiVersion: traefik.io/v1alpha1
kind: IngressRoute
metadata:
  name: vscode
  namespace: $ns
spec:
  entryPoints:
    - websecure
  routes:
    - match: Host("vscode.eiwa.dev") && (Path("/$user") || PathPrefix("/$user/"))
      kind: Rule
      priority: 1000
      middlewares:
        - name: auth
      services:
        - name: vscode
          port: 3000
---
apiVersion: networking.k8s.io/v1
kind: NetworkPolicy
metadata:
  name: vscode
  namespace: $ns
spec:
  podSelector:
    matchLabels:
      app: vscode
  policyTypes:
    - Ingress
    - Egress
  ingress:
    - from:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: kube-system
          podSelector:
            matchLabels:
              app.kubernetes.io/name: traefik
      ports:
        - protocol: TCP
          port: 3000
  egress:
    - to:
        - namespaceSelector:
            matchLabels:
              kubernetes.io/metadata.name: kube-system
          podSelector:
            matchLabels:
              k8s-app: kube-dns
      ports:
        - protocol: UDP
          port: 53
        - protocol: TCP
          port: 53
    - to:
        - ipBlock:
            cidr: 0.0.0.0/0
            except:
              - 10.0.0.0/8
              - 172.16.0.0/12
              - 192.168.0.0/16
              - 169.254.0.0/16
EOF

kubectl -n "$ns" rollout status deployment/vscode --timeout=180s
echo "namespace: $ns"
