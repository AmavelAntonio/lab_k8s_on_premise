variable "do_token" {
    description = "DigitalOcean API Token"
    type        = string
    sensitive   = true
}

variable "region" {
    description = "Region"
    type        = string
    default     = "fra1"
}

variable "droplet_size" {
    description = "Droplet size"
    type        = string
    default     = "s-2vcpu-2gb"
}

variable "ssh_key_fingerprint" {
    description = "SSH key fingerprint from DigitalOcean"
    type        = string
}

variable "node_count" {
description = "Number of nodes"
type        = number
default     = 3
}
