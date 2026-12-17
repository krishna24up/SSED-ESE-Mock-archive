output "app_url" {
  description = "Endpoint for the Terraform-provisioned TaskFlow frontend"
  value       = "http://localhost:${var.frontend_host_port}"
}

output "network_name" {
  description = "Docker bridge network created by Terraform"
  value       = docker_network.tf_app_net.name
}
