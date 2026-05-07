# thesis-iac-monitoring
The repository was created as part of the development of a Bachelor’s thesis at Tallinn University of Technology.
### Thesis title: "Evaluating Infrastructure-as-Code Tools for Monitoring Automation: A Case Study of Terraform and Ansible"

The underlying infrastructure was created on GCP VMs, where services such as Bind9, MySQL, and NGINX, as well as the VMs themselves, were monitored.

The following picture depicts the environment setup.
![Environment setup](image.png)

The following picture depicts the workflows between Prometheus, Grafana and the monitored services.
![Prometheus and Grafana workflows with deployed services](image-1.png)

The following picture depicts the workflows between Zabbix and the monitored services.
![Zabbix workflows with deployed services](image-2.png)