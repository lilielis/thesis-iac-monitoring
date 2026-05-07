variable "root_user" { 
  description = "SSH user for VMs"
  type        = string
}

variable "private_key_path" {
  description = "Path to the private key file"
  type        = string
  sensitive   = true
}

variable "mysql_admin" {
  description = "MySQL admin user"
  type        = string
}

variable "mysql_admin_password" {
  description = "MySQL admin password"
  type        = string
  sensitive   = true
}

variable "mysql_exporter" {
  description = "MySQL exporter user"
  type        = string
}

variable "mysql_exporter_password" {
  description = "MySQL exporter password"
  type        = string
  sensitive   = true
}

variable "alert_email" {
  description = "Alert email"
  type        = string
}

variable "alert_email_password" {
  description = "Alert email password"
  type = string
  sensitive   = true
}

variable "all_servers" {
  description = "All servers in the infrastructure"
  type        = set(string)
}

variable "db_servers" {
  description = "Database servers"
  type        = set(string)
}

variable "web_servers" {
  description = "Web servers"
  type        = set(string)
}

variable "dns_servers" {
  description = "DNS servers"
  type        = set(string)
}

variable "monitoring_servers" {
  description = "Monitoring servers"
  type        = set(string)
}

variable "primary_db" {
  description = "Primary database server"
  type        = string
}

variable "replica_db" {
  description = "Replica database server"
  type        = string
}

variable "backup_server" {
  description = "Backup server"
  type        = string
}

variable "instance_data" {
  description = "Map of instance metadata (IPs, names)"
  type = map(object({
    name    = string
    pub_ip  = string
    priv_ip = string
  }))
}
