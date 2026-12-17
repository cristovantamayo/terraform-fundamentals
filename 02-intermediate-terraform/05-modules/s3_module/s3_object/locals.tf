locals {
  file_extension = lower(try(regex("\\.([^.]+)$", basename(var.src))[0], ""))
  content_type   = lookup(var.file_types, local.file_extension, var.default_file_type)
}
