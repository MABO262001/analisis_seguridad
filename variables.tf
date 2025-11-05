variable "region" {
  description = "Región por defecto para los recursos"
  type        = string
  default     = "us-east-1"
}

# Contraseña movida a SSM
variable "db_password_ssm_path" {
  description = "Ruta del parámetro SSM para contraseña de BD"
  type        = string
  default     = "/secure/database/password"
}

variable "project_prefix" {
  description = "Prefijo para nombrado de recursos"
  type        = string
  default     = "iac-seguro"
}

# Variable para IPs permitidas SSH
variable "allowed_ssh_cidrs" {
  description = "CIDRs permitidos para SSH"
  type        = list(string)
  # Solo redes privadas
  default = ["10.0.0.0/8"]
}
