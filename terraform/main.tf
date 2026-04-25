terraform {
  required_providers {
    digitalocean = {
      source  = "digitalocean/digitalocean"
      version = "~> 2.0"
    }
  }
}

provider "digitalocean" {
  token = var.do_token
}

data "digitalocean_ssh_key" "default" {
  name = "id_ed" # Certifique-se que este nome é igual ao que está na sua conta DO
}

resource "digitalocean_vpc" "k8s_vpc" {
  name     = "k8s-vpc"
  region   = var.region
  ip_range = "10.10.0.0/16"
}

# 1. HAProxy Node
resource "digitalocean_droplet" "haproxy" {
  name     = "lb-proxy"
  region   = var.region
  size     = "s-1vcpu-1gb"
  image    = "ubuntu-22-04-x64"
  vpc_uuid = digitalocean_vpc.k8s_vpc.id
  ssh_keys = [data.digitalocean_ssh_key.default.id]
  tags     = ["k8s-lb"]
}

# 2. Control Plane Nodes (3 máquinas)
resource "digitalocean_droplet" "control_planes" {
  count    = 3
  name     = "cp-${count.index + 1}"
  region   = var.region
  size     = var.droplet_size
  image    = "ubuntu-22-04-x64"
  vpc_uuid = digitalocean_vpc.k8s_vpc.id
  ssh_keys = [data.digitalocean_ssh_key.default.id]
  tags     = ["k8s-control-plane"]

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname k8s-control-plane-${count.index + 1}
    swapoff -a
    sed -i '/ swap / s/^/#/' /etc/fstab
    apt update -y && apt upgrade -y
  EOF
}

# 3. Worker Nodes (3 máquinas)
resource "digitalocean_droplet" "workers" {
  count    = 3
  name     = "wn-${count.index + 1}"
  region   = var.region
  size     = var.droplet_size
  image    = "ubuntu-22-04-x64"
  vpc_uuid = digitalocean_vpc.k8s_vpc.id
  ssh_keys = [data.digitalocean_ssh_key.default.id]
  tags     = ["k8s-worker"]

  user_data = <<-EOF
    #!/bin/bash
    hostnamectl set-hostname k8s-worker-${count.index + 1}
    swapoff -a
    sed -i '/ swap / s/^/#/' /etc/fstab
    apt update -y && apt upgrade -y
  EOF
}

# 4. Firewall Unificado
resource "digitalocean_firewall" "k8s_fw" {
  name = "k8s-firewall"

  droplet_ids = concat(
    [digitalocean_droplet.haproxy.id],
    digitalocean_droplet.control_planes[*].id,
    digitalocean_droplet.workers[*].id
  )

  inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = ["0.0.0.0/0"]
  }

  # Porta da API do Kubernetes (Acesso via LB)
  inbound_rule {
    protocol         = "tcp"
    port_range       = "6443"
    source_addresses = ["0.0.0.0/0"]
  }

  # Permite toda comunicação interna entre as máquinas da VPC
  inbound_rule {
    protocol         = "tcp"
    port_range       = "1-65535"
    source_addresses = ["10.10.0.0/16"]
  }

  inbound_rule {
    protocol         = "udp"
    port_range       = "1-65535"
    source_addresses = ["10.10.0.0/16"]
  }

  # NodePort Services
  inbound_rule {
    protocol         = "tcp"
    port_range       = "30000-32767"
    source_addresses = ["0.0.0.0/0"]
  }

  inbound_rule {
    protocol         = "icmp"
    source_addresses = ["0.0.0.0/0"]
  }

  outbound_rule {
    protocol              = "tcp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0"]
  }

  outbound_rule {
    protocol              = "udp"
    port_range            = "1-65535"
    destination_addresses = ["0.0.0.0/0"]
  }
}