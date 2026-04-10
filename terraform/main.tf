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
  name = "id_ed"
}

resource "digitalocean_vpc" "k8s_vpc" {
    name     = "k8s-vpc"
    region   = var.region
    ip_range = "10.10.0.0/16"
}

#droplets
resource "digitalocean_droplet" "k8s_nodes" {
    count  = var.node_count
    name   = "k8s-node-${count.index + 1}"
    region = var.region
    size   = var.droplet_size
    image  = "ubuntu-22-04-x64"

    vpc_uuid = digitalocean_vpc.k8s_vpc.id
    ssh_keys = [data.digitalocean_ssh_key.default.id]

    tags = ["kubernetes"]

    user_data = <<-EOF
    #!/bin/bash
            hostnamectl set-hostname k8s-node-${count.index + 1}

            # Disable swap
            swapoff -a
            sed -i '/ swap / s/^/#/' /etc/fstab

            apt update -y && apt upgrade -y
            EOF
}

# FIREWALL
resource "digitalocean_firewall" "k8s_fw" {
name = "k8s-firewall"

droplet_ids = digitalocean_droplet.k8s_nodes[*].id

inbound_rule {
    protocol         = "tcp"
    port_range       = "22"
    source_addresses = ["0.0.0.0/0"]
}

inbound_rule {
    protocol         = "tcp"
    port_range       = "6443"
    source_addresses = ["0.0.0.0/0"]
}

inbound_rule {
    protocol         = "tcp"
    port_range       = "2379-2380"
    source_addresses = ["10.10.0.0/16"]
}

inbound_rule {
    protocol         = "tcp"
    port_range       = "10250"
    source_addresses = ["0.0.0.0/0"]
}

inbound_rule {
    protocol         = "tcp"
    port_range       = "10257-10259"
    source_addresses = ["10.10.0.0/16"]
}

inbound_rule {
    protocol         = "tcp"
    port_range       = "10256"
    source_addresses = ["10.10.0.0/16"]
}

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
    port_range            = "0"
    destination_addresses = ["0.0.0.0/0"]
}

outbound_rule {
    protocol              = "udp"
    port_range            = "0"
    destination_addresses = ["0.0.0.0/0"]
}
}
