######### Bind exporter ##########
resource "terraform_data" "install_bind_exporter" {
  for_each = var.dns_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "apt install prometheus-bind-exporter -y",
        "systemctl enable prometheus-bind-exporter",
        "systemctl start prometheus-bind-exporter",
        "echo ARGS=\"--bind.stats-groups=server,view\" > /etc/default/prometheus-bind-exporter",
        "systemctl restart prometheus-bind-exporter"
    ]
  }
}

######### MySQL exporter ##########
resource "terraform_data" "install_mysql_exporter" {
  depends_on = [
    terraform_data.install_bind_exporter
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
        "apt install prometheus-mysqld-exporter -y",
        "echo ARGS=\"--config.my-cnf=/var/lib/prometheus/.my.cnf\" > /etc/default/prometheus-mysqld-exporter"
    ]
  }

  provisioner "file" {
    content = templatefile("${path.module}/exporter_files/my.cnf", {
      mysql_exporter          = var.mysql_exporter
      mysql_exporter_password = var.mysql_exporter_password
    })

    destination = "/var/lib/prometheus/.my.cnf"
  }

  provisioner "remote-exec" {
    inline = [ 
        "chown prometheus:prometheus /var/lib/prometheus/.my.cnf",
        "chmod 400 /var/lib/prometheus/.my.cnf"
    ]
  }
}

resource "mysql_user" "mysql_exporter_user_primary" {
  depends_on = [
    terraform_data.install_mysql_exporter
  ]
  provider           = mysql.primary
  user               = var.mysql_exporter
  host               = "%"
  plaintext_password = var.mysql_exporter_password
}

resource "mysql_grant" "grant_perm_to_mysql_exporter_primary" {
  depends_on = [
    terraform_data.install_mysql_exporter
  ]
  provider   = mysql.primary
  user       = var.mysql_exporter
  host       = "%"
  database   = "*"
  privileges = [ "PROCESS", "REPLICATION CLIENT", "SELECT" ]
}

resource "mysql_user" "mysql_exporter_user_replica" {
  depends_on = [
    terraform_data.install_mysql_exporter
  ]
  provider           = mysql.replica
  user               = var.mysql_exporter
  host               = "%"
  plaintext_password = var.mysql_exporter_password
}

resource "mysql_grant" "grant_perm_to_mysql_exporter_replica" {
  depends_on = [
    terraform_data.install_mysql_exporter
  ]
  provider   = mysql.replica
  user       = var.mysql_exporter
  host       = "%"
  database   = "*"
  privileges = [ "PROCESS", "REPLICATION CLIENT", "SELECT" ]
}

resource "terraform_data" "restart_enable_mysql_exporter" {
  depends_on = [
    mysql_grant.grant_perm_to_mysql_exporter_primary,
    mysql_user.mysql_exporter_user_primary,
    mysql_grant.grant_perm_to_mysql_exporter_replica,
    mysql_user.mysql_exporter_user_replica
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
        "sleep 5",
        "systemctl restart prometheus-mysqld-exporter",
        "systemctl enable prometheus-mysqld-exporter"
    ]
  }
}

######### Nginx exporter ##########
resource "terraform_data" "install_nginx_exporter" {
  depends_on = [
    terraform_data.install_mysql_exporter
  ]

  for_each = var.web_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "apt install prometheus-nginx-exporter -y",
        "systemctl enable prometheus-nginx-exporter",
        "systemctl start prometheus-nginx-exporter",
        "systemctl restart prometheus-nginx-exporter"
    ]
  }
}

######### Node exporter ##########
resource "terraform_data" "install_node_exporter" {
  depends_on = [
    terraform_data.install_nginx_exporter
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
        "apt install prometheus-node-exporter -y",
        "systemctl enable prometheus-node-exporter",
        "systemctl start prometheus-node-exporter",
        "systemctl restart prometheus-node-exporter"
    ]
  }
}

######### Backup exporter ##########
resource "terraform_data" "install_backup_exporter" {
  depends_on = [
    terraform_data.install_node_exporter
  ]

  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[var.backup_server].pub_ip
  }

  provisioner "remote-exec" {
    inline = [ 
        "useradd -m -d /home/backup-exporter -s /bin/bash backup-exporter || true"
    ]
  }

  provisioner "file" {
    source      = "${path.module}/exporter_files/backup-exporter"
    destination = "/usr/local/bin/backup-exporter"
  }

  provisioner "remote-exec" {
    inline = [ 
        "chmod 755 /usr/local/bin/backup-exporter"
    ]
  }

  provisioner "file" {
    source      = "${path.module}/exporter_files/backup-exporter.service"
    destination = "/etc/systemd/system/backup-exporter.service"
  }

  provisioner "remote-exec" {
    inline = [ 
        "systemctl daemon-reload",
        "systemctl start backup-exporter",
        "systemctl enable backup-exporter",
        "systemctl restart backup-exporter"
    ]
  }
}
