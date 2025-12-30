data "oci_identity_availability_domains" "availability_domains" {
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
}