module "network" {
  source = "./network"
  compartment_id = var.compartment_id
}

module "app" {
  source = "./app"
  wind_public_subnet_id = module.network.wind_public_subnet_id
  private_subnet_id = module.network.private_subnet_id
  vcn_id = module.network.vcn_id
  compartment_id = var.compartment_id
}