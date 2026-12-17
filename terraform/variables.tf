variable "environment" {
  description = "Deployment environment label"
  type        = string
  default     = "lab3-iac"
}

variable "frontend_host_port" {
  description = "Host port mapped to the Terraform-managed TaskFlow frontend"
  type        = number
  default     = 8082
}

variable "db_name" {
  description = "PostgreSQL database name"
  type        = string
  default     = "taskflow"
}

variable "db_user" {
  description = "PostgreSQL user"
  type        = string
  default     = "taskflow_user"
}

variable "db_password" {
  description = "Local lab PostgreSQL password"
  type        = string
  sensitive   = true
  default     = "change_this_db_password"
}

variable "jwt_secret" {
  description = "Local lab JWT signing key"
  type        = string
  sensitive   = true
  default     = "ssed_lab3_local_jwt_secret_2026"
}
