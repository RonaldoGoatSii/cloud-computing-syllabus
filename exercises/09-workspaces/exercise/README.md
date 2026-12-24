# 09 — Workspaces

Creates a `dev` and a `staging` cluster from the same code, one environment at a time.

The cluster is created by the Terraform provider `scott-the-programmer/minikube` in the Dev Container. The `kubectl` commands are run in the same terminal, with the context of each cluster.

## Task 1: variables

`variables.tf` defines `nodes` with a validation (1 to 3, with an error message), and `kubernetes_version`, `memory` and `cpus` with defaults. Each variable has a `description`.

## Task 2: locals per workspace

`main.tf` defines a map in `locals` indexed by `terraform.workspace`:

- `dev`: 1 node
- `staging`: 2 nodes

The cluster name includes the workspace (`app-${terraform.workspace}`), so the two clusters have different names (`app-dev` and `app-staging`).

## Task 3: apply and destroy, one environment at a time

### dev

```powershell
terraform workspace select dev
terraform apply
```

Output:

```
var.nodes
  Number of minikube nodes in the cluster (1 to 3).

  Enter a value: 2


Terraform used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  + create

Terraform will perform the following actions:

  # minikube_cluster.app will be created
  + resource "minikube_cluster" "app" {
      + addons                     = [
          + "storage-provisioner-rancher",
        ]
      + apiserver_name             = "minikubeCA"
      + apiserver_names            = (known after apply)
      + apiserver_port             = (known after apply)
      + auto_pause_interval        = 1
      + auto_update_drivers        = true
      + base_image                 = "gcr.io/k8s-minikube/kicbase:v0.0.51@sha256:4a1c825b61479e6c898851ea66f13c620aaeab6002746e95067fc2c4b38a0b24"
      + cache_images               = true
      + cert_expiration            = 1576800
      + client_certificate         = (sensitive value)
      + client_key                 = (sensitive value)
      + cluster_ca_certificate     = (sensitive value)
      + cluster_name               = "app-dev"
      + cni                        = "calico"
      + container_runtime          = "docker"
      + cpus                       = "2"
      + delete_on_failure          = false
      + disable_coredns_log        = false
      + disable_driver_mounts      = false
      + disable_metrics            = false
      + disable_optimizations      = false
      + disk_size                  = "20000mb"
      + dns_domain                 = "cluster.local"
      + dns_proxy                  = false
      + download_only              = false
      + driver                     = "docker"
      + dry_run                    = false
      + embed_certs                = false
      + extra_disks                = 0
      + force                      = false
      + force_systemd              = false
      + ha                         = false
      + host                       = (known after apply)
      + host_dns_resolver          = true
      + host_only_cidr             = "192.168.59.1/24"
      + host_only_nic_type         = "virtio"
      + hyperkit_vsock_ports       = (known after apply)
      + hyperv_use_external_switch = false
      + id                         = (known after apply)
      + insecure_registry          = (known after apply)
      + install_addons             = true
      + interactive                = true
      + iso_url                    = (known after apply)
      + keep_context               = false
      + kvm_gpu                    = false
      + kvm_hidden                 = false
      + kvm_network                = "default"
      + kvm_numa_count             = 1
      + kvm_qemu_uri               = "qemu:///system"
      + mdns                       = false
      + memory                     = "3072mb"
      + mount                      = false
      + mount_9p_version           = "9p2000.L"
      + mount_gid                  = "docker"
      + mount_msize                = 262144
      + mount_port                 = 0
      + mount_string               = "C:\\Users\\tiago:/minikube-host"
      + mount_type                 = "9p"
      + mount_uid                  = "docker"
      + namespace                  = "default"
      + nat_nic_type               = "virtio"
      + native_ssh                 = true
      + network                    = (known after apply)
      + nfs_share                  = (known after apply)
      + nfs_shares_root            = "/nfsshares"
      + no_kubernetes              = false
      + no_vtx_check               = false
      + nodes                      = 1
      + output                     = "text"
      + ports                      = (known after apply)
      + preload                    = true
      + preload_source             = "auto"
      + registry_mirror            = (known after apply)
      + rosetta                    = false
      + service_cluster_ip_range   = "10.96.0.0/12"
      + socket_vmnet_client_path   = "/usr/local/opt/socket_vmnet/bin/socket_vmnet_client"
      + socket_vmnet_path          = "/usr/local/var/run/socket_vmnet"
      + ssh_port                   = 22
      + ssh_user                   = "root"
      + vm                         = false
      + vmnet_offloading           = false
      + wait_timeout               = 6
    }

Plan: 1 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + client_certificate     = (sensitive value)
  + client_key             = (sensitive value)
  + cluster_ca_certificate = (sensitive value)
  + host                   = (known after apply)

Do you want to perform these actions in workspace "dev"?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes

minikube_cluster.app: Creating...
minikube_cluster.app: Still creating... [00m10s elapsed]
minikube_cluster.app: Still creating... [00m20s elapsed]
minikube_cluster.app: Still creating... [00m30s elapsed]
minikube_cluster.app: Still creating... [00m40s elapsed]
minikube_cluster.app: Still creating... [00m50s elapsed]
minikube_cluster.app: Creation complete after 52s [id=app-dev]

Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

Outputs:

client_certificate = <sensitive>
client_key = <sensitive>
cluster_ca_certificate = <sensitive>
host = "https://127.0.0.1:51645"
```

```powershell
terraform workspace list
```

Output:

```
PS C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\09-workspaces\exercise> terraform workspace list
  default
* dev
```

```powershell
kubectl get nodes
```

Output:

```
PS C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\09-workspaces\exercise> kubectl get nodes
NAME      STATUS   ROLES           AGE    VERSION
app-dev   Ready    control-plane   100s   v1.34.0
```

```powershell
terraform destroy
```

Output:

```
var.nodes
  Number of minikube nodes in the cluster (1 to 3).

  Enter a value: 2

minikube_cluster.app: Refreshing state... [id=app-dev]

Terraform used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  - destroy

Terraform will perform the following actions:

  # minikube_cluster.app will be destroyed
  - resource "minikube_cluster" "app" {
      - addons                     = [
          - "default-storageclass",
          - "storage-provisioner",
          - "storage-provisioner-rancher",
        ] -> null
      - apiserver_ips              = [] -> null
      - apiserver_name             = "minikubeCA" -> null
      - apiserver_names            = [] -> null
      - apiserver_port             = 8443 -> null
      - auto_pause_interval        = 1 -> null
      - auto_update_drivers        = true -> null
      - base_image                 = "gcr.io/k8s-minikube/kicbase:v0.0.51@sha256:4a1c825b61479e6c898851ea66f13c620aaeab6002746e95067fc2c4b38a0b24" -> null
      - cache_images               = true -> null
      - cert_expiration            = 1576800 -> null
      - client_certificate         = (sensitive value) -> null
      - client_key                 = (sensitive value) -> null
      - cluster_ca_certificate     = (sensitive value) -> null
      - cluster_name               = "app-dev" -> null
      - cni                        = "calico" -> null
      - container_runtime          = "docker" -> null
      - cpus                       = "2" -> null
      - delete_on_failure          = false -> null
      - disable_coredns_log        = false -> null
      - disable_driver_mounts      = false -> null
      - disable_metrics            = false -> null
      - disable_optimizations      = false -> null
      - disk_size                  = "20000mb" -> null
      - dns_domain                 = "cluster.local" -> null
      - dns_proxy                  = false -> null
      - dns_servers                = [] -> null
      - download_only              = false -> null
      - driver                     = "docker" -> null
      - dry_run                    = false -> null
      - embed_certs                = false -> null
      - extra_config               = [] -> null
      - extra_disks                = 0 -> null
      - force                      = false -> null
      - force_systemd              = false -> null
      - ha                         = false -> null
      - host                       = "https://127.0.0.1:51645" -> null
      - host_dns_resolver          = true -> null
      - host_only_cidr             = "192.168.59.1/24" -> null
      - host_only_nic_type         = "virtio" -> null
      - hyperkit_vsock_ports       = [] -> null
      - hyperv_use_external_switch = false -> null
      - id                         = "app-dev" -> null
      - insecure_registry          = [] -> null
      - install_addons             = true -> null
      - interactive                = true -> null
      - iso_url                    = [
          - "https://github.com/kubernetes/minikube/releases/download/v1.39.0/minikube-v1.39.0-amd64.iso",
        ] -> null
      - keep_context               = false -> null
      - kvm_gpu                    = false -> null
      - kvm_hidden                 = false -> null
      - kvm_network                = "default" -> null
      - kvm_numa_count             = 1 -> null
      - kvm_qemu_uri               = "qemu:///system" -> null
      - mdns                       = false -> null
      - memory                     = "3072mb" -> null
      - mount                      = false -> null
      - mount_9p_version           = "9p2000.L" -> null
      - mount_gid                  = "docker" -> null
      - mount_msize                = 262144 -> null
      - mount_port                 = 0 -> null
      - mount_string               = "C:\\Users\\tiago:/minikube-host" -> null
      - mount_type                 = "9p" -> null
      - mount_uid                  = "docker" -> null
      - namespace                  = "default" -> null
      - nat_nic_type               = "virtio" -> null
      - native_ssh                 = true -> null
      - nfs_share                  = [] -> null
      - nfs_shares_root            = "/nfsshares" -> null
      - no_kubernetes              = false -> null
      - no_vtx_check               = false -> null
      - nodes                      = 1 -> null
      - output                     = "text" -> null
      - ports                      = [] -> null
      - preload                    = true -> null
      - preload_source             = "auto" -> null
      - registry_mirror            = [] -> null
      - rosetta                    = false -> null
      - service_cluster_ip_range   = "10.96.0.0/12" -> null
      - socket_vmnet_client_path   = "/usr/local/opt/socket_vmnet/bin/socket_vmnet_client" -> null
      - socket_vmnet_path          = "/usr/local/var/run/socket_vmnet" -> null
      - ssh_port                   = 22 -> null
      - ssh_user                   = "root" -> null
      - vm                         = false -> null
      - vmnet_offloading           = false -> null
      - wait_timeout               = 6 -> null
        # (11 unchanged attributes hidden)
    }

Plan: 0 to add, 0 to change, 1 to destroy.

Changes to Outputs:
  - client_certificate     = (sensitive value) -> null
  - client_key             = (sensitive value) -> null
  - cluster_ca_certificate = (sensitive value) -> null
  - host                   = "https://127.0.0.1:51645" -> null

Do you really want to destroy all resources in workspace "dev"?
  Terraform will destroy all your managed infrastructure, as shown above.
  There is no undo. Only 'yes' will be accepted to confirm.

  Enter a value: yes

minikube_cluster.app: Destroying... [id=app-dev]
minikube_cluster.app: Still destroying... [id=app-dev, 00m10s elapsed]
minikube_cluster.app: Destruction complete after 16s

Destroy complete! Resources: 1 destroyed.
```

### staging

```powershell
terraform workspace select staging
terraform apply
```

Output:

```
var.nodes
  Number of minikube nodes in the cluster (1 to 3).

  Enter a value: 2


Terraform used the selected providers to generate the following execution plan. Resource actions are indicated with the following symbols:
  + create

Terraform will perform the following actions:

  # minikube_cluster.app will be created
  + resource "minikube_cluster" "app" {
      + addons                     = [
          + "storage-provisioner-rancher",
        ]
      + apiserver_name             = "minikubeCA"
      + apiserver_names            = (known after apply)
      + apiserver_port             = (known after apply)
      + auto_pause_interval        = 1
      + auto_update_drivers        = true
      + base_image                 = "gcr.io/k8s-minikube/kicbase:v0.0.51@sha256:4a1c825b61479e6c898851ea66f13c620aaeab6002746e95067fc2c4b38a0b24"
      + cache_images               = true
      + cert_expiration            = 1576800
      + client_certificate         = (sensitive value)
      + client_key                 = (sensitive value)
      + cluster_ca_certificate     = (sensitive value)
      + cluster_name               = "app-staging"
      + cni                        = "calico"
      + container_runtime          = "docker"
      + cpus                       = "2"
      + delete_on_failure          = false
      + disable_coredns_log        = false
      + disable_driver_mounts      = false
      + disable_metrics            = false
      + disable_optimizations      = false
      + disk_size                  = "20000mb"
      + dns_domain                 = "cluster.local"
      + dns_proxy                  = false
      + download_only              = false
      + driver                     = "docker"
      + dry_run                    = false
      + embed_certs                = false
      + extra_disks                = 0
      + force                      = false
      + force_systemd              = false
      + ha                         = false
      + host                       = (known after apply)
      + host_dns_resolver          = true
      + host_only_cidr             = "192.168.59.1/24"
      + host_only_nic_type         = "virtio"
      + hyperkit_vsock_ports       = (known after apply)
      + hyperv_use_external_switch = false
      + id                         = (known after apply)
      + insecure_registry          = (known after apply)
      + install_addons             = true
      + interactive                = true
      + iso_url                    = (known after apply)
      + keep_context               = false
      + kvm_gpu                    = false
      + kvm_hidden                 = false
      + kvm_network                = "default"
      + kvm_numa_count             = 1
      + kvm_qemu_uri               = "qemu:///system"
      + mdns                       = false
      + memory                     = "3072mb"
      + mount                      = false
      + mount_9p_version           = "9p2000.L"
      + mount_gid                  = "docker"
      + mount_msize                = 262144
      + mount_port                 = 0
      + mount_string               = "C:\\Users\\tiago:/minikube-host"
      + mount_type                 = "9p"
      + mount_uid                  = "docker"
      + namespace                  = "default"
      + nat_nic_type               = "virtio"
      + native_ssh                 = true
      + network                    = (known after apply)
      + nfs_share                  = (known after apply)
      + nfs_shares_root            = "/nfsshares"
      + no_kubernetes              = false
      + no_vtx_check               = false
      + nodes                      = 2
      + output                     = "text"
      + ports                      = (known after apply)
      + preload                    = true
      + preload_source             = "auto"
      + registry_mirror            = (known after apply)
      + rosetta                    = false
      + service_cluster_ip_range   = "10.96.0.0/12"
      + socket_vmnet_client_path   = "/usr/local/opt/socket_vmnet/bin/socket_vmnet_client"
      + socket_vmnet_path          = "/usr/local/var/run/socket_vmnet"
      + ssh_port                   = 22
      + ssh_user                   = "root"
      + vm                         = false
      + vmnet_offloading           = false
      + wait_timeout               = 6
    }

Plan: 1 to add, 0 to change, 0 to destroy.

Changes to Outputs:
  + client_certificate     = (sensitive value)
  + client_key             = (sensitive value)
  + cluster_ca_certificate = (sensitive value)
  + host                   = (known after apply)

Do you want to perform these actions in workspace "staging"?
  Terraform will perform the actions described above.
  Only 'yes' will be accepted to approve.

  Enter a value: yes

minikube_cluster.app: Creating...
minikube_cluster.app: Still creating... [00m10s elapsed]
minikube_cluster.app: Still creating... [00m20s elapsed]
minikube_cluster.app: Still creating... [00m30s elapsed]
minikube_cluster.app: Still creating... [00m40s elapsed]
minikube_cluster.app: Still creating... [00m50s elapsed]
minikube_cluster.app: Still creating... [01m00s elapsed]
minikube_cluster.app: Still creating... [01m10s elapsed]
minikube_cluster.app: Creation complete after 1m19s [id=app-staging]

Apply complete! Resources: 1 added, 0 changed, 0 destroyed.

Outputs:

client_certificate = <sensitive>
client_key = <sensitive>
cluster_ca_certificate = <sensitive>
host = "https://127.0.0.1:63409"
```

```powershell
terraform workspace list
```

Output:

```

PS C:\Users\tiago\Documents\programacao\cloud-computing-syllabus\exercises\09-workspaces\exercise> terraform workspace list
  default
  dev
* staging
```

```powershell
kubectl get nodes
```

Output:

```
minikube   STATUS   ROLES           AGE   VERSION
app-staging       Ready    control-plane   83s   v1.34.0
app-staging-m02   Ready    <none>          42s   v1.34.0
```

## Task 4: when one workspace per environment is not enough

When `staging` needs to test a new provider or Kubernetes version before `dev`, workspaces are not enough because both environments share the same `main.tf` and `required_providers` block, so the change would affect both at the same time. Instead, I would use separate root directories per environment (`dev/` and `staging/`), each pinning its own versions, with shared code extracted into a reusable module.
