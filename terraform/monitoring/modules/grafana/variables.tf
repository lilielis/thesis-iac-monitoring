variable "root_user" { 
  description = "SSH user for VMs"
  type        = string
}

variable "private_key_path" {
  description = "Path to the private key file"
  type        = string
}

variable "grafana_user" {
  description = "Grafana user"
  type = string
}

variable "grafana_password" {
  description = "Grafana password"
  type = string
  sensitive = true
}

variable "alert_email" {
  description = "Alert email"
  type = string
}

variable "alert_email_password" {
  description = "Alert email password"
  type = string
  sensitive = true
}

variable "all_servers" {
  description = "All servers in the infrastructure"
  type        = set(string)
}

variable "monitoring_server" {
  description = "Monitoring (Prometheus) server"
  type        = string
}

variable "monitoring_servers" {
  description = "Monitoring (Prometheus) server"
  type        = set(string)
}

variable "instance_data" {
  description = "Map of instance metadata (IPs, names)"
  type = map(object({
    name    = string
    pub_ip  = string
    priv_ip = string
  }))
}
