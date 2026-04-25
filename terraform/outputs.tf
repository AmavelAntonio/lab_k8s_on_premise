output "nodes_summary" {
  value = {
    lb   = digitalocean_droplet.haproxy.ipv4_address
    cps  = digitalocean_droplet.control_planes[*].ipv4_address
    wns  = digitalocean_droplet.workers[*].ipv4_address
  }
}

