terraform {
  required_providers {
    libvirt = {
        source = "dmacvicar/libvirt"
        version = "~> 0.9.0"
    }
  }
  required_version = ">= 1.11.0"
}

