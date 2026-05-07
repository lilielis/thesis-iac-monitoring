variable "zabbix_user" {
  description = "Zabbix user"
  type        = string
}

variable "zabbix_password" {
  description = "Zabbix password"
  type        = string
  sensitive   = true
}

variable "alert_email" {
  description = "Alert email"
  type        = string
}

variable "alert_email_password" {
  description = "Alert email password"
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

variable "instance_data" {
  description = "Map of instance metadata (IPs, names)"
  type = map(object({
    name    = string
    pub_ip  = string
    priv_ip = string
  }))
}

