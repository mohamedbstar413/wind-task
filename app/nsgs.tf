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
  destination               = oci_core_network_security_group.wind_vm_nsg.id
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

