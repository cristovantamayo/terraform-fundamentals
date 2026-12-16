locals {
  instance_number = lookup(var.instance_number, var.environment, 0)

  file_ext    = "zip"
  object_name = "meu-arquivo-gerado-de-um-template"

  common_tags = {
    "Owner" = "Cristovan Tamayo"
    "Year"  = "2026"
  }
}
