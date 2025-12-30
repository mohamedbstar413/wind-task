resource "oci_core_vcn" "wind_vcn" {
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

