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

variable "zabbix_db_user" {
  description = "Zabbix database user"
  type        = string
}

variable "zabbix_db_password" {
  description = "Zabbix database user password"
  type        = string
  sensitive   = true
}

variable "zabbix_db" {
  description = "Zabbix database"
  type        = string
}

variable "zabbix_monitor_user" {
  description = "Zabbix monitor user"
  type        = string
}

variable "zabbix_monitor_password" {
  description = "Zabbix monitor user password"
  type        = string
  sensitive   = true
}

variable "zabbix_url" {
  description = "Zabbix url"
  type        = string
}

variable "all_servers" {
  description = "All servers in the infrastructure"
  type        = set(string)
}

variable "db_servers" {
  description = "Database servers"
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

variable "monitoring_server" {
  description = "Monitoring (Prometheus) server"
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

