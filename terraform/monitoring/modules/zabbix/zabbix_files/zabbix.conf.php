<?php
// Zabbix GUI configuration file.

$DB['TYPE']                             = 'MYSQL';
$DB['SERVER']                   = '${mysql_host}';
$DB['PORT']                             = '3306';
$DB['DATABASE']                 = '${zabbix_db}';
$DB['USER']                             = '${zabbix_db_user}';
$DB['PASSWORD']                 = '${zabbix_db_password}';

// Schema name. Used for PostgreSQL.
$DB['SCHEMA']                   = '';

// Used for TLS connection.
$DB['ENCRYPTION']               = false;
$DB['KEY_FILE']                 = '';
$DB['CERT_FILE']                = '';
$DB['CA_FILE']                  = '';
$DB['VERIFY_HOST']              = true;
$DB['CIPHER_LIST']              = '';

// Vault configuration. Used if database credentials are stored in Vault secrets manager.
$DB['VAULT']                    = '';
$DB['VAULT_URL']                = '';
$DB['VAULT_PREFIX']             = '';
$DB['VAULT_DB_PATH']    = '';
$DB['VAULT_TOKEN']              = '';
$DB['VAULT_CERT_FILE']  = '';
$DB['VAULT_KEY_FILE']   = '';

// Uncomment and set to desired values to override Zabbix hostname/IP and port.
$ZBX_SERVER                  = '${zabbix_host}';
$ZBX_SERVER_PORT             = '10051';
$ZBX_SERVER_NAME                = 'zabbix_server';

$IMAGE_FORMAT_DEFAULT   = IMAGE_FORMAT_PNG;
