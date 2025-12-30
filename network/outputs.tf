output "vcn_id" {
  value = oci_core_vcn.wind_vcn.id
}

output "private_subnet_id" {
  value = oci_core_subnet.wind_private_subnet.id
}

output "wind_public_subnet_id" {
  value = oci_core_subnet.wind_public_subnet.id
}