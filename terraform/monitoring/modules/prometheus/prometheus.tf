######### Prometheus ##########
locals {
    prometheus_jobs = {
    linux-0 = {
      name   = "linux-0"
      target = "thesis-vm-0"
      port   = 9100
    }
    linux-1 = {
      name   = "linux-1"
      target = "thesis-vm-1"
      port   = 9100
    }
    linux-2 = {
      name   = "linux-2"
      target = "thesis-vm-2"
      port   = 9100
    }
    linux-3 = {
      name   = "linux-3"
      target = "thesis-vm-3"
      port   = 9100
    }
    mysql-0 = {
      name   = "mysql-0"
      target = "thesis-vm-0"
      port   = 9104
    }
    mysql-1 = {
      name   = "mysql-1"
      target = "thesis-vm-1"
      port   = 9104
    }
    bind-0 = {
      name   = "bind-0"
      target = "thesis-vm-0"
      port   = 9119
    }
    bind-1 = {
      name   = "bind-1"
      target = "thesis-vm-1"
      port   = 9119
    }
    nginx-0 = {
      name   = "nginx-0"
      target = "thesis-vm-0"
      port   = 9113
    }
    nginx-1 = {
      name   = "nginx-1"
      target = "thesis-vm-1"
      port   = 9113
    }
    nginx-2 = {
      name   = "nginx-2"
      target = "thesis-vm-2"
      port   = 9113
    }
    loki = {
      name = "loki"
      target = "thesis-vm-1"
      port = 3100
    }
    promtail-0 = {
      name   = "promtail-0"
      target = "thesis-vm-0"
      port   = 9080
    }
    promtail-1 = {
      name   = "promtail-1"
      target = "thesis-vm-1"
      port   = 9080
    }
    promtail-2 = {
      name   = "promtail-2"
      target = "thesis-vm-2"
      port   = 9080
    }
    promtail-3 = {
      name   = "promtail-3"
      target = "thesis-vm-3"
      port   = 9080
    }
    backup = {
      name   = "backup"
      target = "thesis-vm-3"
      port   = 2112
    }
  }
}

resource "terraform_data" "install_configure_prometheus" {
  depends_on = [
    terraform_data.install_backup_exporter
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
        "apt install prometheus -y"
    ]
  }

  provisioner "file" {
    content = templatefile("${path.module}/prometheus_files/prometheus.yml", {
      prometheus_jobs = local.prometheus_jobs
    })

    destination = "/etc/prometheus/prometheus.yml"
  }

  provisioner "file" {
    source      = "${path.module}/prometheus_files/prometheus"
    destination = "/etc/default/prometheus"
  }

  provisioner "file" {
    content = templatefile("${path.module}/prometheus_files/backup-cron", {
      backup_server = var.instance_data[var.backup_server].pub_ip
    })

    destination = "/etc/cron.d/prometheus-backup"
  }

  provisioner "remote-exec" {
    inline = [ 
        "systemctl restart prometheus",
        "systemctl enable prometheus",
        "mkdir /var/lib/prometheus/metrics2/snapshots",
        "chown prometheus:prometheus /var/lib/prometheus/metrics2/snapshots"
    ]
  }
}

######### Prometheus Alertmanager ##########
resource "terraform_data" "install_configure_prometheus_alertmanager" {
  depends_on = [
    terraform_data.install_configure_prometheus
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
        "apt install prometheus-alertmanager -y"
    ]
  }

  provisioner "file" {
    content = templatefile("${path.module}/prometheus_files/alertmanager.yml", {
      alert_email          = var.alert_email
      alert_email_password = var.alert_email_password
    })

    destination = "/etc/prometheus/alertmanager.yml"
  }

  provisioner "file" {
    source      = "${path.module}/prometheus_files/alertmanager"
    destination = "/etc/prometheus/alertmanager"
  }

  provisioner "remote-exec" {
    inline = [ 
        "mkdir /etc/prometheus/rules"
    ]
  }

  provisioner "file" {
    source      = "${path.module}/prometheus_files/rules.yml"
    destination = "/etc/prometheus/rules/rules.yml"
  }

  provisioner "remote-exec" {
    inline = [ 
        "systemctl restart prometheus-alertmanager",
        "systemctl restart prometheus",
        "systemctl enable prometheus-alertmanager"
    ]
  }
}
