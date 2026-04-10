output "node_ips" {
    value = digitalocean_droplet.k8s_nodes[*].ipv4_address
}
