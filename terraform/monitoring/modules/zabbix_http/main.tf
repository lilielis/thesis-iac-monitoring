terraform {
  required_providers {
    zabbix = {
      source  = "tpretz/zabbix"
      version = "~> 0.17"
    }
    http = {
      source  = "hashicorp/http"
      version = "3.5.0"
    }
  }
}
