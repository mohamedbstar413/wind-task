# 🌊 Wind Integrated Solutions - Task

## 🔧 Module Details

### Network Module

Creates the foundational network infrastructure:

- **VCN**: 10.0.0.0/16 address space
- **Public Subnet**: 10.0.1.0/24 (regional for load balancer)
- **Private Subnet**: 10.0.3.0/24 (for application servers)
- **Internet Gateway**: Public internet access
- **NAT Gateway**: Private subnet outbound access
- **Route Tables**: Separate routing for public/private subnets

### App Module

Deploys the application infrastructure:

- **Load Balancer**: Flexible shape (10-100 Mbps), regional deployment
- **Backend Set**: Round-robin load balancing with health checks
- **Compute Instance**: VM.Standard.E4.Flex (1 OCPU, 8GB RAM)
- **Network Security Groups**: 
  - LB NSG: Allows HTTP from internet, egress to backend
  - VM NSG: Allows HTTP from LB only, egress to internet

## 🔐 Security Features

### Network Security Groups

**Load Balancer NSG**
- Ingress: Port 80 from 0.0.0.0/0 (internet)
- Egress: Port 80 to VM NSG only

**VM NSG**
- Ingress: Port 80 from LB NSG only
- Egress: All ports to internet (for updates)

### Private Backend Servers

- No public IP addresses assigned
- Not directly accessible from internet
- All traffic flows through load balancer
- Outbound access via NAT Gateway

## 📊 Resource Details

### Load Balancer Specifications

| Property | Value |
|----------|-------|
| Type | Flexible Shape |
| Min Bandwidth | 10 Mbps |
| Max Bandwidth | 100 Mbps |
| Visibility | Public |
| Deployment | Regional (Multi-AD) |
| Protocol | HTTP (Port 80) |
| Health Check | HTTP GET / |

### Compute Instance Specifications

| Property | Value |
|----------|-------|
| Shape | VM.Standard.E4.Flex |
| OCPUs | 1 |
| Memory | 8 GB |
| OS | Ubuntu 22.04 LTS |
| Network | Private (no public IP) |
| Availability Domain | First available AD |






---
