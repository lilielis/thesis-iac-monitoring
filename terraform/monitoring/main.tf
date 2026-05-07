module "prometheus" {
  source = "./modules/prometheus"
  providers = {
    mysql.primary  = mysql.primary
    mysql.replica  = mysql.replica
  }
  # VARS
  root_user               = var.root_user
  private_key_path        = var.private_key_path
  mysql_admin             = var.mysql_admin   
  mysql_admin_password    = var.mysql_admin_password
  mysql_exporter          = var.mysql_exporter
  mysql_exporter_password = var.mysql_exporter_password
  alert_email             = var.alert_email
  alert_email_password    = var.alert_email_password
  # LOCALS
  all_servers        = local.all_servers
  db_servers         = local.db_servers
  web_servers        = local.web_servers
  dns_servers        = local.dns_servers
  monitoring_servers = local.monitoring_servers
  primary_db         = local.primary_db
  replica_db         = local.replica_db
  backup_server      = local.backup_server
  instance_data      = local.instance_data
}

module "grafana" {
  source = "./modules/grafana"
  # VARS
  root_user            = var.root_user
  private_key_path     = var.private_key_path
  grafana_user         = var.grafana_user
  grafana_password     = var.grafana_password
  alert_email          = var.alert_email
  alert_email_password = var.alert_email_password
  # LOCALS
  all_servers        = local.all_servers
  monitoring_server  = local.monitoring_server
  monitoring_servers = local.monitoring_servers
  instance_data      = local.instance_data
}

module "zabbix" {
  source = "./modules/zabbix"
  providers = {
    mysql.primary  = mysql.primary
    mysql.replica  = mysql.replica
  }
  # VARS
  root_user               = var.root_user
  private_key_path        = var.private_key_path
  mysql_admin             = var.mysql_admin   
  mysql_admin_password    = var.mysql_admin_password
  zabbix_db_user          = var.zabbix_db_user 
  zabbix_db_password      = var.mysql_exporter_password
  zabbix_db               = var.zabbix_db
  zabbix_monitor_user     = var.zabbix_monitor_user
  zabbix_monitor_password = var.zabbix_monitor_password
  # LOCALS
  zabbix_url         = local.zabbix_url
  all_servers        = local.all_servers
  db_servers         = local.db_servers
  monitoring_servers = local.monitoring_servers
  monitoring_server  = local.monitoring_server
  primary_db         = local.primary_db
  replica_db         = local.replica_db
  backup_server      = local.backup_server
  instance_data      = local.instance_data
}

module "zabbix_http" {
  source = "./modules/zabbix_http"
  # VARS
  zabbix_user             = var.zabbix_user
  zabbix_password         = var.zabbix_password
  alert_email             = var.alert_email
  alert_email_password    = var.alert_email_password
  # LOCALS
  zabbix_url         = local.zabbix_url
  all_servers        = local.all_servers
  db_servers         = local.db_servers
  web_servers        = local.web_servers
  dns_servers        = local.dns_servers
  monitoring_servers = local.monitoring_servers
  instance_data      = local.instance_data
}

data "google_compute_instance" "vms" {
  for_each = toset([
    "thesis-vm-0",
    "thesis-vm-1",
    "thesis-vm-2",
    "thesis-vm-3"
  ])

  name = each.key
  zone = var.zone
}

locals {
  all_servers        = toset(keys(data.google_compute_instance.vms))
  db_servers         = toset(["thesis-vm-0", "thesis-vm-1"])
  web_servers        = toset(["thesis-vm-0", "thesis-vm-1", "thesis-vm-2"])
  dns_servers        = toset(["thesis-vm-0", "thesis-vm-1"])
  monitoring_servers = toset([ "thesis-vm-2"])

  primary_db        = "thesis-vm-0"
  replica_db        = "thesis-vm-1"
  backup_server     = "thesis-vm-3"
  monitoring_server = "thesis-vm-2"

  instance_data = {
    for name, vm in data.google_compute_instance.vms :
    name => {
      name    = name
      pub_ip  = vm.network_interface[0].access_config[0].nat_ip
      priv_ip = vm.network_interface[0].network_ip
    }
  }

  zabbix_url = "http://${local.instance_data[local.monitoring_server].pub_ip}/zabbix/api_jsonrpc.php"
}
