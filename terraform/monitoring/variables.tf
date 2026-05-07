variable "project_id" {
  description = "GCP project ID"
  type        = string
}

variable "region" { 
  description = "Region used for creating sources"
  type        = string
}

variable "zone" { 
  description = "Zone used for creating sources"
  type        = string
}

variable "instance_type" {
  description = "GCP compute instance type" 
  type        = string
}

variable "ssh_user" { 
  description = "SSH user for VMs"
  type        = string
}

variable "root_user" { 
  description = "SSH user for VMs"
  type        = string
}

variable "public_key_path" {
  description = "Path to the public key file"
  type        = string
  sensitive   = true
}

variable "private_key_path" {
  description = "Path to the private key file"
  type        = string
  sensitive   = true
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

variable "mysql_exporter" {
  description = "MySQL exporter user"
  type = string
}

variable "mysql_exporter_password" {
  description = "MySQL exporter password"
  type = string
  sensitive = true
}

variable "mysql_admin" {
  description = "MySQL admin user"
  type = string
}

variable "mysql_admin_password" {
  description = "MySQL admin password"
  type = string
  sensitive = true
}

variable "zabbix_db_user" {
  description = "Zabbix database user"
  type = string
}

variable "zabbix_db_password" {
  description = "Zabbix database user password"
  type = string
  sensitive = true
}

variable "zabbix_db" {
  description = "Zabbix database"
  type = string
}

variable "zabbix_monitor_user" {
  description = "Zabbix monitor user"
  type = string
}

variable "zabbix_monitor_password" {
  description = "Zabbix monitor user password"
  type = string
  sensitive = true
}

variable "zabbix_user" {
  description = "Zabbix user"
  type = string
}

variable "zabbix_password" {
  description = "Zabbix password"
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

