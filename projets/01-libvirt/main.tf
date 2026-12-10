resource "libvirt_volume" "disk" {
  name = "workflow-demo.qcow2"
  pool = "default"
  target = {
    format = { type = "qcow2"}
  }
create = {
    content = {
      url = pathexpand("~/images/ubuntu-24.04-cloudimg.img")
    }
  }
}

resource "libvirt_domain" "vm" {
  name = "workflow-demo"
  type = "kvm"
  memory = 512
  memory_unit = "MiB"
  vcpu = 1
  running = true

  os = {
    type = "hvm"
    type_arch = "x86_64"
    type_machine = "q35"
  }

  devices = {
    disks = [
        {
            source = {
                file = {file = libvirt_volume.disk.path}
            }
            target = {
                dev = "vda"
                bus = "virtio"
            }
            driver = { type = "qcow2"}        
        }   
    ]
    interfaces = [
        {
            model = { type = "virtio" }
            source = { network = { network = "default"}}
        }
    ]
  }
}

