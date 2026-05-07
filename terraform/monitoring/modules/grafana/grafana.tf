locals {
  grafana_alert = {
    "mysql-0" = {
      query = "mysql_up"
    }
    "mysql-1" = {
      query = "mysql_up"
    }
    "bind-0" = {
      query = "bind_up"
    }
    "bind-1" = {
      query = "bind_up"
    }
    "nginx-0" = {
      query = "nginx_up"
    }
    "nginx-1" = {
      query = "nginx_up"
    }
    "nginx-2" = {
      query = "nginx_up"
    }
  }
}

resource "terraform_data" "install_grafana" {
  for_each = var.monitoring_servers
  connection {
    type        = "ssh"
    user        = var.root_user
    private_key = file(var.private_key_path)
    host        = var.instance_data[each.key].pub_ip
  }
  
  # Install grafana
  provisioner "remote-exec" {
    inline = [ 
        # Install prerequisites package
        "apt-get install -y apt-transport-https wget gnupg",
        # Import thr GPG keys
        "mkdir -p /etc/apt/keyrings",
        "wget -O /etc/apt/keyrings/grafana.asc https://apt.grafana.com/gpg-full.key",
        "chmod 644 /etc/apt/keyrings/grafana.asc",
        # Add a repository for stable main
        "echo 'deb [signed-by=/etc/apt/keyrings/grafana.asc] https://apt.grafana.com stable main' | tee -a /etc/apt/sources.list.d/grafana.list",
        # update the list of available packages
        "apt-get update",
        # Install grafana
        "apt-get install grafana -y"
     ]
  }

  provisioner "file" {
    content = templatefile("${path.module}/grafana_files/grafana.ini", {
      grafana_url          = "http://${var.instance_data[var.monitoring_server].pub_ip}/grafana"
      grafana_user         = var.grafana_user
      grafana_password     = var.grafana_password
      alert_email          = var.alert_email
      alert_email_password = var.alert_email_password
    })

    destination = "/etc/grafana/grafana.ini"
  }  

  provisioner "remote-exec" {
    inline = [ 
        "sudo systemctl restart grafana-server",
        "sudo systemctl enable grafana-server"
    ]
  }
}

resource "grafana_data_source" "prometheus" {
  depends_on = [
    terraform_data.install_grafana
  ]

  type        = "prometheus"
  name        = "Prometheus"
  access_mode = "proxy"
  url         = "http://thesis-vm-2:9090/prometheus/"
  is_default  = false
}

resource "grafana_data_source" "loki" {
  depends_on = [
    terraform_data.install_grafana
  ]

  type        = "loki"
  name        = "Loki"
  access_mode = "proxy"
  url         = "http://thesis-vm-1:3100"
  is_default  = false
}

resource "grafana_dashboard" "import_dashboards" {
  depends_on = [
    terraform_data.install_grafana
  ]
  for_each = toset(["main", "logs", "mysql", "backups"])

  config_json = file("${path.module}/grafana_files/${each.key}.json")
}

resource "grafana_contact_point" "admin_contact_point" {
  depends_on = [
    terraform_data.install_grafana
  ]
  name = "Admin"
  email {
    addresses               = ["${var.alert_email}"]
    single_email            = true
    disable_resolve_message = false
  }
}

resource "grafana_folder" "create_folders" {
  depends_on = [
    terraform_data.install_grafana
  ]
  for_each = toset(["services", "RAM", "disk", "CPU"])
  title = each.key
}

resource "grafana_rule_group" "create_services_rules" {
  depends_on = [
    terraform_data.install_grafana
  ]
  org_id           = 1
  name             = "${each.key} down"
  folder_uid       = grafana_folder.create_folders["services"].uid
  interval_seconds = 60

  for_each = local.grafana_alert
  rule {
    name           = "${each.key} down"
    condition      = "C"
    data {
      ref_id     = "A"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = grafana_data_source.prometheus.uid
      model = jsonencode({
        datasource    = {
          type = "prometheus"
        }
        editorMode    = "builder"
        expr          = "${each.value.query}{job=\"${each.key}\"}"
        hide          = false
        instant       = true
        intervalMs    = 1000
        legendFormat  = "__auto"
        maxDataPoints = 43200
        range         = false
        refId         = "A"
      })
    }
    data {
      ref_id     = "C"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = "__expr__"
      model = jsonencode({
        conditions = [{
          evaluator = {
            params = [0]
            type   = "eq"
          }
            operator = {
            type = "and"
          }
          query = {
            params = ["C"]
          }
          reducer = {
            params = []
            type   = "last"
          }
          type = "query"
          unloadEvaluator = {
            params = [1]
            type   = "ne"
          }
        }]
        datasource = {
          type = "__expr__"
          uid  = "__expr__"
        }
        expression     = "A"
        intervalMs     = 1000
        maxDataPoints  = 43200
        refId          = "C"
        type           = "threshold"
      })
    }
    no_data_state  = "NoData"
    exec_err_state = "Error"
    for            = "1m"
    annotations = {
      summary = "${each.key} is down"
    }
    is_paused = false
    notification_settings {
      contact_point = "Admin"
    }
  }
}

resource "grafana_rule_group" "create_RAM_rules" {
  depends_on = [
    terraform_data.install_grafana
  ]

  org_id           = 1
  name             = "High memory consumption ${each.key}."
  folder_uid       = grafana_folder.create_folders["RAM"].uid
  interval_seconds = 60

  for_each = var.all_servers
  rule {
    name           = "High memory consumption ${each.key}."
    condition      = "C"
    data {
      ref_id     = "A"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = grafana_data_source.prometheus.uid
      model = jsonencode({
        datasource    = {
          type = "prometheus"
        }
        editorMode    = "code"
        expr          = "(node_memory_Active_bytes{instance=\"${each.key}:9100\"} * 100) / node_memory_MemTotal_bytes{instance=\"${each.key}:9100\"}"
        instant       = true
        intervalMs    = 1000
        legendFormat  = "__auto"
        maxDataPoints = 43200
        range         = false
        refId         = "A"
      })
    }
    data {
      ref_id     = "C"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = "__expr__"
      model = jsonencode({
        conditions = [{
          evaluator = {
            params = [70]
            type   = "gt"
          }
            operator = {
            type = "and"
          }
          query = {
            params = ["C"]
          }
          reducer = {
            params = []
            type   = "last"
          }
          type = "query"
          unloadEvaluator = {
            params = [70]
            type   = "lt"
          }
        }]
        datasource = {
          type = "__expr__"
          uid  = "__expr__"
        }
        expression     = "A"
        intervalMs     = 1000
        maxDataPoints  = 43200
        refId          = "C"
        type           = "threshold"
      })
    }
    no_data_state  = "NoData"
    exec_err_state = "Error"
    for            = "1m"
    annotations = {
      summary = "High memory consumption in ${each.key}."
    }
    is_paused = false
    notification_settings {
      contact_point = "Admin"
    }
  }
}

resource "grafana_rule_group" "create_disk_rules" {
  depends_on = [
    terraform_data.install_grafana
  ]

  org_id           = 1
  name             = "Disk getting full ${each.key}."
  folder_uid       = grafana_folder.create_folders["disk"].uid
  interval_seconds = 60

  for_each = var.all_servers
  rule {
    name           = "Disk getting full ${each.key}."
    condition      = "C"
    data {
      ref_id     = "A"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = grafana_data_source.prometheus.uid
      model = jsonencode({
        datasource    = {
          type = "prometheus"
        }
        editorMode    = "code"
        expr          = "(node_filesystem_size_bytes{mountpoint=\"/\", instance=\"${each.key}:9100\"} - node_filesystem_avail_bytes{mountpoint=\"/\", instance=\"${each.key}:9100\"}) / 1000000000"
        hide          = false
        instant       = true
        intervalMs    = 1000
        legendFormat  = "__auto"
        maxDataPoints = 43200
        range         = false
        refId         = "A"
      })
    }
    data {
      ref_id     = "C"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = "__expr__"
      model = jsonencode({
        conditions = [{
          evaluator = {
            params = [6]
            type   = "gt"
          }
            operator = {
            type = "and"
          }
          query = {
            params = ["C"]
          }
          reducer = {
            params = []
            type   = "last"
          }
          type = "query"
          unloadEvaluator = {
            params = [6]
            type   = "lt"
          }
        }]
        datasource = {
          type = "__expr__"
          uid  = "__expr__"
        }
        expression     = "A"
        intervalMs     = 1000
        maxDataPoints  = 43200
        refId          = "C"
        type           = "threshold"
      })
    }
    no_data_state  = "NoData"
    exec_err_state = "Error"
    for            = "1m"
    annotations = {
      summary = "Disk getting full ${each.key}."
    }
    is_paused = false
    notification_settings {
      contact_point = "Admin"
    }
  }
}

resource "grafana_rule_group" "create_CPU_rules" {
  depends_on = [
    terraform_data.install_grafana
  ]

  org_id           = 1
  name             = "CPU high utilisation on ${each.key}."
  folder_uid       = grafana_folder.create_folders["CPU"].uid
  interval_seconds = 60

  for_each = var.all_servers
  rule {
    name           = "CPU high utilisation on ${each.key}."
    condition      = "C"
    data {
      ref_id     = "A"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = grafana_data_source.prometheus.uid
      model = jsonencode({
        datasource    = {
          type = "prometheus"
        }
        editorMode    = "code"
        expr          = "100 - (avg by(instance) (rate(node_cpu_seconds_total{mode=\"idle\", instance=\"${each.key}:9100\"}[5m]))*100)"
        instant       = true
        intervalMs    = 1000
        legendFormat  = "__auto"
        maxDataPoints = 43200
        range         = false
        refId         = "A"
      })
    }
    data {
      ref_id     = "C"
      relative_time_range {
        from = 600
        to   = 0
      }
      datasource_uid = "__expr__"
      model = jsonencode({
        conditions = [{
          evaluator = {
            params = [70]
            type   = "gt"
          }
            operator = {
            type = "and"
          }
          query = {
            params = ["C"]
          }
          reducer = {
            params = []
            type   = "last"
          }
          type = "query"
          unloadEvaluator = {
            params = [70]
            type   = "lt"
          }
        }]
        datasource = {
          type = "__expr__"
          uid  = "__expr__"
        }
        expression     = "A"
        intervalMs     = 1000
        maxDataPoints  = 43200
        refId          = "C"
        type           = "threshold"
      })
    }
    no_data_state  = "NoData"
    exec_err_state = "Error"
    for            = "1m"
    annotations = {
      summary = "CPU high utilisation on ${each.key}."
    }
    is_paused = false
    notification_settings {
      contact_point = "Admin"
    }
  }
}
