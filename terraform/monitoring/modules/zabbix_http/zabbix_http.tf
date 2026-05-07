resource "zabbix_hostgroup" "create_db_server_group" {
  name = "Database servers"
}

resource "zabbix_hostgroup" "create_nginx_server_group" {
  name = "Nginx servers"
}

resource "zabbix_hostgroup" "create_bind9_server_group" {
  name = "Bind servers"
}

data "zabbix_hostgroup" "get_zabbix_server_group" {
  name = "Zabbix servers"
}

data "zabbix_hostgroup" "get_linux_server_group" {
  name = "Linux servers"
}

data "zabbix_template" "get_zabbix_srv_health_template" {
  name = "Zabbix server health"
}

data "zabbix_template" "get_linux_agent_template" {
  name = "Linux by Zabbix agent"
}

data "zabbix_template" "get_nginx_agent_template" {
  name = "Nginx by Zabbix agent"
}

data "zabbix_template" "get_mysql_agent_template" {
  name = "MySQL by Zabbix agent"
}

data "http" "get_zabbix_auth_token" {
  url    = var.zabbix_url
  request_headers = {
    Content-Type  = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
    jsonrpc = "2.0"
    method  = "user.login"
    params  = {
      username = var.zabbix_user
      password = var.zabbix_password
    }
    id = 1
  })
}

locals {
  zabbix_auth_token = jsondecode(data.http.get_zabbix_auth_token.response_body).result
  media_type_id     = jsondecode(data.http.get_media_type_for_admin.response_body).result[0].mediatypeid
}

data "http" "import_zabbix_bind_template" {
  depends_on = [
    data.zabbix_template.get_mysql_agent_template
  ]
  url    = var.zabbix_url
  request_headers = {
    Authorization = "Bearer ${local.zabbix_auth_token}"
    Content-Type  = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
    jsonrpc = "2.0"
    method  = "configuration.import"
    params  = {
      format = "yaml"
      rules = {
        templates = {
          createMissing = true
        }
        items = {
          createMissing = true
        }
        graphs = {
          createMissing = true
        }
        triggers = {
          createMissing = true
        }
      }
      source = file("${path.module}/zabbix_files/template_bind9_stat.yaml")
    }
    id = 1
  })
}

data "zabbix_template" "get_bind9_agent_template" {
  depends_on = [
    data.http.import_zabbix_bind_template
  ]
  name = "Bind9 agent"
}

resource "zabbix_host" "create_linux_hosts" {
  for_each  = var.all_servers 
  host      = "Linux ${var.instance_data[each.key].name}"
  groups    = [
    data.zabbix_hostgroup.get_linux_server_group.id
  ]
  templates = [ 
    data.zabbix_template.get_linux_agent_template.id
  ]
  interface {
    type = "agent"
    main = true
    ip   = var.instance_data[each.key].priv_ip
    dns  = var.instance_data[each.key].name
    port = "10050"
  }
}

resource "zabbix_host" "create_mysql_hosts" {
  for_each  = var.db_servers 
  host      = "MySQL ${var.instance_data[each.key].name}"
  groups    = [
    zabbix_hostgroup.create_db_server_group.id
  ]
  templates = [ 
    data.zabbix_template.get_mysql_agent_template.id
  ]
  interface {
    type = "agent"
    main = true
    ip   = var.instance_data[each.key].priv_ip
    dns  = var.instance_data[each.key].name
    port = "10050"
  }
}

resource "zabbix_host" "create_nginx_hosts" {
  for_each  = var.web_servers 
  host      = "Nginx ${var.instance_data[each.key].name}"
  groups    = [
    zabbix_hostgroup.create_nginx_server_group.id
  ]
  templates = [ 
    data.zabbix_template.get_nginx_agent_template.id
  ]
  interface {
    type = "agent"
    main = true
    ip   = var.instance_data[each.key].priv_ip
    dns  = var.instance_data[each.key].name
    port = "10050"
  }
}

resource "zabbix_host" "create_bind9_hosts" {
  depends_on = [ data.zabbix_template.get_bind9_agent_template, zabbix_hostgroup.create_bind9_server_group ]
  for_each = var.dns_servers 
  host     = "Bind9 ${var.instance_data[each.key].name}"
  groups   = [
    zabbix_hostgroup.create_bind9_server_group.id
  ]
  templates = [ 
    data.zabbix_template.get_bind9_agent_template.id
  ]
  interface {
    type = "agent"
    main = true
    ip   = var.instance_data[each.key].priv_ip
    dns  = var.instance_data[each.key].name
    port = "10050"
  }
}

resource "zabbix_host" "create_zabbix_hosts" {
  for_each  = var.monitoring_servers
  host      = "Zabbix ${var.instance_data[each.key].name}"
  groups    = [
    data.zabbix_hostgroup.get_zabbix_server_group.id
  ]
  templates = [ 
    data.zabbix_template.get_zabbix_srv_health_template.id
  ]
  interface {
    type = "agent"
    main = true
    ip   = var.instance_data[each.key].priv_ip
    dns  = var.instance_data[each.key].name
    port = "10050"
  }
}

data "http" "create_media_type_for_admin" {
  url = var.zabbix_url
  request_headers = {
    Authorization = "Bearer ${local.zabbix_auth_token}"
    Content-Type = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
  jsonrpc = "2.0",
  method = "mediatype.create",
  params = {
    name = "Gmail Admin notifications"
    provider = 1
    type = 0
    smtp_authentication = 1
    username = var.alert_email
    passwd = var.alert_email_password
    smtp_email = var.alert_email
    smtp_server = "smtp.gmail.com"
    smtp_port = "587"
    smtp_helo = "gmail.com"
    smtp_security = 1
    message_format = 0
    status = 0
    message_templates = [
      {
        "eventsource": "0",
        "recovery": "0",
        "subject": "Problem: {EVENT.NAME}",
        "message": "Problem {EVENT.NAME} on host {HOST.NAME} started at {EVENT.TIME} on {EVENT.DATE}. Problem severity is {EVENT.SEVERITY} and operational data is {EVENT.OPDATA}."
      },
      {
        "eventsource": "0",
        "recovery": "1",
        "subject": "Resolved in {EVENT.DURATION}: {EVENT.NAME}",
        "message": "Problem {EVENT.NAME} on host {HOST.NAME} has been resolved at {EVENT.RECOVERY.TIME} on {EVENT.RECOVERY.DATE}."
      },
      {
        "eventsource": "0",
        "recovery": "2",
        "subject": "Updated problem in {EVENT.AGE}: {EVENT.NAME}",
        "message": "{USER.FULLNAME} {EVENT.UPDATE.ACTION} problem {EVENT.NAME} on host {HOST.NAME} at {EVENT.UPDATE.DATE} {EVENT.UPDATE.TIME}."
      }
    ]}
    id = 1
  })
}

data "http" "get_media_type_for_admin" {
  depends_on = [ data.http.create_media_type_for_admin ]
  url = var.zabbix_url
  request_headers = {
    Authorization = "Bearer ${local.zabbix_auth_token}"
    Content-Type = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
  jsonrpc = "2.0",
  method = "mediatype.get",
  params = {
    filter = {
      name = "Gmail Admin notifications"
    }
  }
  id = 1
  })
}

data "http" "add_media_to_admin_user" {
  url = var.zabbix_url
  request_headers = {
    Authorization = "Bearer ${local.zabbix_auth_token}"
    Content-Type = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
    jsonrpc = "2.0",
    method = "user.update",
    params = {
      userid = 1
      user_medias = [
        {
          mediatypeid = local.media_type_id
          sendto = var.alert_email
        }
      ]
    }
    id = 1
  })
}

data "http" "create_action_for_admin" {
  url = var.zabbix_url
  request_headers = {
    Authorization = "Bearer ${local.zabbix_auth_token}"
    Content-Type = "application/json-rpc"
  }
  method = "POST"
  request_body = jsonencode({
    jsonrpc = "2.0",
    method = "action.create",
    params = {
      name = "Send alert to admin"
      eventsource = 0
      status = 0
      esc_period = "1h"
      operations = [
        {
          operationtype = 0
          opmessage = {
              default_msg = 1
              mediatypeid = local.media_type_id
          }
          opmessage_usr = [
            {
              userid = "1"
            }
          ]
        }
      ]
      recovery_operations = [
        {
          operationtype = 0
          opmessage = {
              default_msg = 1
              mediatypeid = local.media_type_id
          }
          opmessage_usr = [
            {
              userid = "1"
            }
          ]
        }
      ]
      update_operations = [
        {
          operationtype = 0
          opmessage = {
              default_msg = 1
              mediatypeid = local.media_type_id
          }
          opmessage_usr = [
            {
              userid = "1"
            }
          ]
        }
      ]
    }
    id = 1
  })
}

