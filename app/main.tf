# vm in private subnet
resource "oci_core_instance" "private_vm" {
  compartment_id      = var.compartment_id
  availability_domain = data.oci_identity_availability_domains.availability_domains.availability_domains[0].name
  display_name        = "Backend Vm"
  shape               = "VM.Standard.E4.Flex"

  shape_config {
    ocpus         = 1
    memory_in_gbs = 8
  }

  create_vnic_details {
    subnet_id        = var.private_subnet_id
    assign_public_ip = false

    nsg_ids = [
      oci_core_network_security_group.wind_vm_nsg.id
    ]
  }

  source_details {
    source_type = "image"
    source_id   =  data.oci_core_images.ubuntu_images.images[0].id
  }
}


resource "oci_load_balancer_load_balancer" "wind_public_lb" {
  compartment_id = var.compartment_id
  display_name   = "Wind Public LB"
  shape          = "flexible"

  shape_details {
    minimum_bandwidth_in_mbps = 10
    maximum_bandwidth_in_mbps = 100
  }

  subnet_ids = [
    var.wind_public_subnet_id #regional subnet
  ]

  network_security_group_ids = [
    oci_core_network_security_group.wind_lb_nsg.id
  ]

  is_private = false
}

resource "oci_load_balancer_backend_set" "wind_backend_set" {
  name             = "app-backend-set"
  load_balancer_id = oci_load_balancer_load_balancer.wind_public_lb.id
  policy           = "ROUND_ROBIN"

  health_checker {
    protocol = "HTTP"
    url_path = "/"
    port     = 80
  }
}

resource "oci_load_balancer_backend" "wind_backend" {
  load_balancer_id = oci_load_balancer_load_balancer.wind_public_lb.id
  backend_set_name = oci_load_balancer_backend_set.wind_backend_set.name

  ip_address = oci_core_instance.private_vm.private_ip
  port       = 80
  weight     = 1
}


resource "oci_load_balancer_listener" "wind_http_listener" {
  load_balancer_id         = oci_load_balancer_load_balancer.wind_public_lb.id
  name                     = "http"
  default_backend_set_name = oci_load_balancer_backend_set.wind_backend_set.name
  port                     = 80
  protocol                 = "HTTP"
}
