# Notions 

Infrastructure as Code (IaC) tools allow you to manage infrastructure with configuration files rather than through a graphical user interface. IaC allows you to build, change, and manage your infrastructure in a safe, consistent, and repeatable way by defining resource configurations that you can version, reuse, and share.


![Terraform architecture](./assets/Architecture%20cloud%20Ultre%20automatisée.png)

To deploy infrastructure with Terraform:

- Scope - Identify the infrastructure for your project.
- Author - Write the configuration for your infrastructure.
- Initialize - Install the plugins Terraform needs to manage the infrastructure.
- Plan - Preview the changes Terraform will make to match your configuration.
- Apply - Make the planned changes.


[Installation](https://developer.hashicorp.com/terraform/tutorials/docker-get-started/install-cli)

[Terraform registry](https://registry.terraform.io/providers/kreuzwerker/docker/latest/docs?utm_source=chatgpt.com) : Consultez les paramètres du provider

[Terraform aws](https://registry.terraform.io/modules/terraform-aws-modules/vpc/aws/3.14.0)