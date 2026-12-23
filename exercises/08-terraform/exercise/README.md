# Exercise 08 — Terraform Minikube Cluster

## Commands used

```bash
terraform init -upgrade
terraform apply
kubectl get nodes
minikube addons list -p app
terraform plan
terraform destroy -auto-approve
minikube profile list
```

## Change plan & impact (`cpus`)

Output of `terraform plan` after changing `cpus` from `2` to `3` in `main.tf`:

```text
Terraform will perform the following actions:

  # minikube_cluster.app must be replaced
-/+ resource "minikube_cluster" "app" {
      - apiserver_ips              = [] -> null
      ~ apiserver_names            = [] -> (known after apply)
      ~ apiserver_port             = 8443 -> (known after apply)
      ~ client_certificate         = (sensitive value)
      ~ client_key                 = (sensitive value)
      ~ cluster_ca_certificate     = (sensitive value)
      ~ cpus                       = "2" -> "3" # forces replacement
      - dns_servers                = [] -> null
      - extra_config               = [] -> null
      ~ host                       = "[https://127.0.0.1:62678](https://127.0.0.1:62678)" -> (known after apply)
      ~ hyperkit_vsock_ports       = [] -> (known after apply)
      ~ id                         = "app" -> (known after apply)
      ~ insecure_registry          = [] -> (known after apply)
      ~ iso_url                    = [
          - "[https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-v1.39.0-amd64.iso](https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-v1.39.0-amd64.iso)",
        ] -> (known after apply)
      + network                    = (known after apply)
      ~ nfs_share                  = [] -> (known after apply)
      ~ ports                      = [] -> (known after apply)
      ~ registry_mirror            = [] -> (known after apply)
        # (77 unchanged attributes hidden)
    }

Plan: 1 to add, 0 to change, 1 to destroy.

Changes to Outputs:
  ~ client_certificate     = (sensitive value)
  ~ client_key             = (sensitive value)
  ~ cluster_ca_certificate = (sensitive value)
  ~ host                   = "[https://127.0.0.1:62678](https://127.0.0.1:62678)" -> (known after apply)
```

- **In-place vs Replacement:** The change is made **by replacement** (`-/+ resource "minikube_cluster" "app"`, `Plan: 1 to add, 0 to change, 1 to destroy`). Changing `cpus` from `"2"` to `"3"` forces replacement of the resource in provider `scott-the-programmer/minikube` (`v0.8.1`), which destroys the existing cluster, creates a new one, and regenerates the `host` and certificate outputs.

## `minikube profile list` after `terraform destroy`

```text
┌──────────┬────────┬────────────┬──────────────┬─────────┬────────┬───────┬────────────────┬────────────────────┐
│ PROFILE  │ DRIVER │  RUNTIME   │      IP      │ VERSION │ STATUS │ NODES │ ACTIVE PROFILE │ ACTIVE KUBECONTEXT │
├──────────┼────────┼────────────┼──────────────┼─────────┼────────┼───────┼────────────────┼────────────────────┤
│ minikube │ docker │ containerd │ 192.168.49.2 │ v1.37.0 │        │ 1     │ *              │                    │
└──────────┴────────┴────────────┴──────────────┴─────────┴────────┴───────┴────────────────┴────────────────────┘
```

The `app` profile is no longer listed, confirming that `terraform destroy` removed the 2-node cluster completely. (The remaining `minikube` entry is the unrelated default stopped profile.)
