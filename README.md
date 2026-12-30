# cert-keycloak

Keycloak: the sign-in (OIDC) provider for Teleport.

| Path | What | Applied by |
|---|---|---|
| `cluster/` | The `cert-keycloak` EKS cluster and its registration with Argo CD on the hub | OpenTofu |
| `deploy/` | Keycloak, the realm `cert`, its secrets and its public address. The operator is listed in `cluster/argocd.tf` | Argo CD |

## Install

Needs cert-cnpg running, because all of Keycloak's data is in its Postgres.

```sh
cd cluster && tofu init && tofu apply
aws eks update-kubeconfig --name cert-keycloak --region us-east-1
```

Argo CD on the hub installs everything inside the cluster.

## Admin console

`/admin` isn't public. Reach it through a port-forward:

```sh
kubectl -n keycloak port-forward svc/keycloak-service 8080:8080
# http://localhost:8080/admin/
```

Signing in goes through the public address, so the `master` realm's login page is public.
Use a strong password and OTP.

After the first install:

1. Sign in with the temporary admin:
   ```sh
   kubectl -n keycloak get secret keycloak-initial-admin -o go-template='{{range $k,$v := .data}}{{$k}}: {{$v | base64decode}}{{"\n"}}{{end}}'
   ```
2. In realm `master`, create your own admin: set a password, assign the realm
   role `admin`, and add the required action *Configure OTP*. Turn on brute force
   detection under *Realm settings → Security defenses*.
3. Sign in as that admin and delete `temp-admin`.
4. In realm `cert`, create your user: set an email, turn on *Email verified*,
   set a password, and join the group `teleport-admins`.

On a rebuilt cluster `keycloak-initial-admin` doesn't work. Your own admin is in
the database and still does.

## Sign-in

| | |
|---|---|
| Your account | `https://keycloak.cert.trentonvanderwert.com` |
| Issuer | `https://keycloak.cert.trentonvanderwert.com/realms/cert` |
| Client | `teleport`, secret in Secrets Manager at `cert-teleport/oidc` (`client_secret`) |
| Groups | in the `groups` claim |

`deploy/realm.yaml` only creates the realm. Later changes to it do nothing: make
them in the admin console. That includes the client secret, which has to be the
same in Keycloak and in Secrets Manager.

## Switch off

1. `tofu apply -var argo_managed=false`, then wait until the only
   `cert-keycloak-*` Applications left on the hub are the two `aws-*` ones, and
   the load balancer is gone. This should print nothing:
   ```sh
   aws resourcegroupstaggingapi get-resources --region us-east-1 \
     --resource-type-filters elasticloadbalancing:loadbalancer \
     --tag-filters Key=elbv2.k8s.aws/cluster,Values=cert-keycloak \
     --query 'ResourceTagMappingList[].ResourceARN' --output text
   ```
2. `tofu apply -var argo_managed=false -var enabled=false`.

Or run the `cluster` workflow on GitHub with the action `switch-off`.

Users and settings are in Postgres on cert-cnpg, so they are back after the next
`tofu apply`.
