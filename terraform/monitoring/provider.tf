terraform {
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
    grafana = {
      source  = "grafana/grafana"
      version = ">= 2.9.0"
    }
    mysql = {
      source  = "petoju/mysql"
      version = "3.0.91"
    }
    http = {
      source  = "hashicorp/http"
      version = "3.5.0"
    }
    zabbix = {
      source = "tpretz/zabbix"
    }
  }
}

provider "zabbix" {
  url = local.zabbix_url
  username = var.zabbix_user
  password = var.zabbix_password
}

provider "google" {
  project = var.project_id
  region  = var.region
  zone    = var.zone
}

provider "grafana" {
  url    = "http://${local.instance_data[local.monitoring_server].pub_ip}/grafana"
  auth   = "${var.grafana_user}:${var.grafana_password}"
  org_id = "1"
}

provider "mysql" {
  alias    = "primary"
  endpoint = "${local.instance_data[local.primary_db].pub_ip}:3306"
  username = var.mysql_admin
  password = var.mysql_admin_password
}

provider "mysql" {
  alias    = "replica"
  endpoint = "${local.instance_data[local.replica_db].pub_ip}:3306"
  username = var.mysql_admin
  password = var.mysql_admin_password
}
