terraform {
  required_providers {
    mysql = {
      source  = "petoju/mysql"
      version = "3.0.91"
      configuration_aliases = [ mysql.primary, mysql.replica ]
    }
  }
}
