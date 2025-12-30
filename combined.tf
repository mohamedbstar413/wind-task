module "network" {
  source = "./network"
  compartment_id = var.compartment_id
}

module "app" {
  source = "./app"
  wind_public_subnet_id = module.network.wind_public_subnet_id
  private_subnet_id = module.network.private_subnet_id
  vcn_id = module.network.vcn_id
}resource "oci_core_vcn" "wind_vcn" {
    compartment_id = var.compartment_id
    cidr_blocks = var.vcn_cidr_blocks
    display_name = "Wind VCN"
}

resource "oci_core_internet_gateway" "wind_igw" {
    compartment_id = var.compartment_id
    vcn_id = oci_core_vcn.wind_vcn.id

    enabled = true
    display_name = "Wind IGW"
}

resource "oci_core_nat_gateway" "wind_nat_gw" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.wind_vcn.id
  display_name   = "Wind NAT Gateway"
}

resource "oci_core_route_table" "wind_public_route_table" {
    compartment_id = var.compartment_id
    vcn_id = oci_core_vcn.wind_vcn.id

    display_name = "Wind Public Route Table"
    

    route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_internet_gateway.wind_igw.id
  }
}

resource "oci_core_route_table" "wind_private_route_table" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.wind_vcn.id
  display_name   = "Wind Private Route Table"

  route_rules {
    destination       = "0.0.0.0/0"
    destination_type  = "CIDR_BLOCK"
    network_entity_id = oci_core_nat_gateway.wind_nat_gw.id
  }
}

# regional public subnet for load balancer
resource "oci_core_subnet" "wind_public_subnet" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.wind_vcn.id
  cidr_block     = "10.0.1.0/24"
  display_name   = "wind public subnet"

  route_table_id            = oci_core_route_table.wind_public_route_table.id
  prohibit_public_ip_on_vnic = false
}


resource "oci_core_subnet" "wind_private_subnet" {
  compartment_id = var.compartment_id
  vcn_id         = oci_core_vcn.wind_vcn.id
  cidr_block     = "10.0.3.0/24"
  display_name   = "wind private subnet"

  route_table_id  = oci_core_route_table.wind_private_route_table.id
  prohibit_public_ip_on_vnic = true
}

variable "compartment_id" {
  type = string
}

variable "vcn_cidr_blocks" {
  type = string
  default = "10.0.0.0/16"
}output "vcn_id" {
  value = oci_core_vcn.wind_vcn.id
}

output "private_subnet_id" {
  value = oci_core_subnet.wind_private_subnet.id
}

output "wind_public_subnet_id" {
  value = oci_core_subnet.wind_public_subnet.id
}  variable "tenancy_ocid" {
    type = string
  }
  variable "user_ocid" {
    type = string
  }
  variable "fingerprint" {
    type = string
  }
  variable "private_key_path" {
    type = string
  }
  variable "region" {
    type = string
  }

  variable "compartment_id" {
    type = string
  }# vm in private subnet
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
  default_backend_set_name = oci_load_balancer_backend_set.backend_set.name
  port                     = 80
  protocol                 = "HTTP"
}
resource "oci_core_network_security_group" "wind_lb_nsg" {
  compartment_id = var.compartment_id
  vcn_id         = var.vcn_id
  display_name   = "LB NSG"
}

resource "oci_core_network_security_group_security_rule" "wind_lb_ingress_http" {
  network_security_group_id = oci_core_network_security_group.wind_lb_nsg.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                     = "0.0.0.0/0"
  source_type                = "CIDR_BLOCK"

  tcp_options {
    destination_port_range {
      min = 80
      max = 80
    }
  }
}

resource "oci_core_network_security_group_security_rule" "wind_lb_egress_to_vm" {
  network_security_group_id = oci_core_network_security_group.wind_lb_nsg.id
  direction                 = "EGRESS"
  protocol                  = "6" 
  destination               = oci_core_network_security_group.vm_nsg.id
  destination_type          = "NETWORK_SECURITY_GROUP"

  tcp_options {
    destination_port_range {
      min = 80
      max = 80
    }
  }
}


resource "oci_core_network_security_group" "wind_vm_nsg" {
  compartment_id = var.compartment_id
  vcn_id         = var.vcn_id
  display_name   = "VM NSG"
}

resource "oci_core_network_security_group_security_rule" "vm_ingress_from_lb" {
  network_security_group_id = oci_core_network_security_group.wind_vm_nsg.id
  direction                 = "INGRESS"
  protocol                  = "6"
  source                     = oci_core_network_security_group.wind_lb_nsg.id
  source_type                = "NETWORK_SECURITY_GROUP"

  tcp_options {
    destination_port_range {
      min = 80
      max = 80
    }
  }
}

resource "oci_core_network_security_group_security_rule" "wind_vm_egress_all" {
  network_security_group_id = oci_core_network_security_group.wind_vm_nsg.id
  direction                 = "EGRESS"
  protocol                  = "all"
  destination               = "0.0.0.0/0"
  destination_type          = "CIDR_BLOCK"
}

variable "private_subnet_id" {
  type = string
}

variable "wind_public_subnet_id" {
  type = string
}

variable "vcn_id" {
  type = string
}output "wind_lb_public_ip" {
  value = oci_load_balancer_load_balancer.ip_address_details.ip_address
}data "oci_identity_availability_domains" "availability_domains" {
  compartment_id = var.compartment_id
}

data "oci_core_images" "ubuntu_images" {
  compartment_id           = var.compartment_id
  operating_system         = "Canonical Ubuntu"
  operating_system_version = "22.04"  # or "20.04", "24.04"
  shape                    = "VM.Standard.E4.Flex"
  
  # Get the most recent image
  sort_by   = "TIMECREATED"
  sort_order = "DESC"
}terraform {
  required_providers {
    oci = {
      source  = "oracle/oci"
    }
  }
}

provider "oci" {
  tenancy_ocid     = var.tenancy_ocid
  user_ocid        = var.user_ocid
  fingerprint      = var.fingerprint
  private_key_path = var.private_key_path
  region           = var.region
}
