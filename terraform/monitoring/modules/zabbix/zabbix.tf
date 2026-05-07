resource "terraform_data" "install_zabbix_repository" {
  for_each = var.all_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "sudo wget https://repo.zabbix.com/zabbix/7.4/release/ubuntu/pool/main/z/zabbix-release/zabbix-release_latest_7.4+ubuntu24.04_all.deb",
        "sudo dpkg -i zabbix-release_latest_7.4+ubuntu24.04_all.deb",
        "sudo apt update"
    ]
  }
}

resource "terraform_data" "install_configure_zabbix_server" {
  depends_on = [
    terraform_data.configure_zabbix_db
  ]

  for_each = var.monitoring_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "sudo apt install zabbix-server-mysql zabbix-frontend-php php8.3-fpm -y"
    ]
  }
  
  provisioner "file" {
    content = templatefile("${path.module}/zabbix_files/zabbix_server.conf", {
      zabbix_db_host = var.instance_data[var.primary_db].pub_ip
      zabbix_db_user = var.zabbix_db_user
      zabbix_db_password = var.zabbix_db_password
    })

    destination = "/etc/zabbix/zabbix_server.conf"
  }

  provisioner "file" {
    source = "${path.module}/zabbix_files/php.ini"
    destination = "/etc/php/8.3/fpm/php.ini"
  }

  provisioner "file" {
    content = templatefile("${path.module}/zabbix_files/zabbix.conf.php", {
      mysql_host = var.instance_data[var.primary_db].name
      zabbix_db = var.zabbix_db
      zabbix_db_user = var.zabbix_db_user
      zabbix_db_password = var.zabbix_db_password
      zabbix_host = var.instance_data[var.monitoring_server].name
    })

    destination = "/etc/zabbix/web/zabbix.conf.php"
  }

  provisioner "remote-exec" {
    inline = [
        "sudo chmod 640 /etc/zabbix/zabbix_server.conf", 
        "sudo chmod 640 /etc/php/8.3/fpm/php.ini",
        "sudo chown www-data:www-data /etc/zabbix/web/zabbix.conf.php",
        "sudo chmod 640 /etc/zabbix/web/zabbix.conf.php",
        "sudo systemctl restart php8.3-fpm",
        "sudo systemctl enable php8.3-fpm",
        "sudo systemctl restart zabbix-server",
        "sudo systemctl enable zabbix-server"
    ]
  }
}

resource "mysql_database" "create_zabbix_db" {
  provider              = mysql.primary
  name                  = "${var.zabbix_db}"
  default_character_set = "utf8mb4"
  default_collation     = "utf8mb4_bin"
}

resource "mysql_user" "zabbix_db_user" {
  provider             = mysql.primary
  user                 = var.zabbix_db_user
  host                 = "%"
  plaintext_password   = var.zabbix_db_password
}

resource "mysql_grant" "grant_permissions_to_zabbix" {
  provider   = mysql.primary
  user       = var.zabbix_db_user
  host       = "%"
  database   = "${var.zabbix_db}"
  privileges = [ "ALL" ]
}

resource "terraform_data" "configure_zabbix_db" {
  depends_on = [
    mysql_grant.grant_permissions_to_zabbix,
    mysql_database.create_zabbix_db,
    mysql_user.zabbix_db_user,
    terraform_data.install_zabbix_repository
  ]

  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[var.primary_db].pub_ip
  }

  provisioner "remote-exec" {
    inline = [
        "mysql -u${var.mysql_admin} -p${var.mysql_admin_password} -e \"SET GLOBAL log_bin_trust_function_creators = 1;\"",
        "apt install zabbix-sql-scripts -y",
        "zcat /usr/share/zabbix/sql-scripts/mysql/server.sql.gz | mysql -f -u${var.zabbix_db_user} -p${var.zabbix_db_password} ${var.zabbix_db} 2>/dev/null",
        "mysql -u${var.mysql_admin} -p${var.mysql_admin_password} ${var.zabbix_db} -e \"UPDATE users SET passwd = '\\$2b\\$10\\$1kwWihusuWg4REPudvJw5OCjdjRV9kHeICvTdISppiyiS88/WWwnO' WHERE username = 'Admin';\""
    ]
  }
}

resource "terraform_data" "configure_zabbix_backup" {
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[var.replica_db].pub_ip
  }

  provisioner "remote-exec" {
    inline = [
        "mkdir /home/backup/zabbix",
        "chown backup:backup /home/backup/zabbix"
    ]
  }
  provisioner "file" {
    content = templatefile("${path.module}/zabbix_files/backup-cron", {
      backup_server = var.backup_server
    })
    destination = "/etc/cron.d/zabbix-backup"
  }
}

resource "terraform_data" "install_configure_zabbix_agent" {
  depends_on = [
    terraform_data.install_configure_zabbix_server
  ]

  for_each = var.all_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "sudo apt install zabbix-agent -y"
    ]
  }

  provisioner "file" {
    content = templatefile("${path.module}/zabbix_files/zabbix_agentd.conf", {
      zabbix_pub_ip  = var.instance_data[var.monitoring_server].pub_ip
      zabbix_host    = var.instance_data[var.monitoring_server].name
      zabbix_priv_ip = var.instance_data[var.monitoring_server].priv_ip
      hostname       = var.instance_data[each.key].name
    })

    destination = "/etc/zabbix/zabbix_agentd.conf"
  }

  provisioner "remote-exec" {
    inline = [
        "sudo chown zabbix:zabbix /etc/zabbix/zabbix_agentd.conf", 
        "sudo chmod 640 /etc/zabbix/zabbix_agentd.conf",
        "sudo systemctl restart zabbix-agent",
        "sudo systemctl enable zabbix-agent"
    ]
  }
}

resource "mysql_user" "zabbix_monitor_user_primary" {
  provider             = mysql.primary
  user                 = var.zabbix_monitor_user
  host                 = "%"
  plaintext_password   = var.zabbix_monitor_password
}

resource "mysql_grant" "grant_perm_to_zabbix_monitor_user_primary" {
  provider   = mysql.primary
  user       = var.zabbix_monitor_user
  host       = "%"
  database   = "*"
  privileges = [ "PROCESS", "REPLICATION CLIENT", "SELECT" ]
}

resource "mysql_user" "zabbix_monitor_user_replica" {
  provider             = mysql.replica
  user                 = var.zabbix_monitor_user
  host                 = "%"
  plaintext_password   = var.zabbix_monitor_password
}

resource "mysql_grant" "grant_perm_to_zabbix_monitor_user_replica" {
  provider   = mysql.replica
  user       = var.zabbix_monitor_user
  host       = "%"
  database   = "*"
  privileges = [ "PROCESS", "REPLICATION CLIENT", "SELECT" ]
}

resource "terraform_data" "install_configure_zabbix_mysql_agent" {
  depends_on = [
    terraform_data.install_configure_zabbix_agent
  ]

  for_each = var.db_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "sudo apt install mysql-client -y",
        "mkdir /var/lib/zabbix"
    ]
  }

  provisioner "file" {
    source = "${path.module}/zabbix_files/template_db_mysql.conf"
    destination = "/etc/zabbix/zabbix_agentd.d/template_db_mysql.conf"
  }

  provisioner "file" {
    content = templatefile("${path.module}/zabbix_files/.my.cnf", {
      zabbix_monitor_user = var.zabbix_monitor_user
      zabbix_monitor_password = var.zabbix_monitor_password
    })

    destination = "/var/lib/zabbix/.my.cnf"
  }

  provisioner "remote-exec" {
    inline = [ 
        "chown zabbix:zabbix /var/lib/zabbix/.my.cnf",
        "chmod 640 /var/lib/zabbix/.my.cnf",
    ]
  }
}