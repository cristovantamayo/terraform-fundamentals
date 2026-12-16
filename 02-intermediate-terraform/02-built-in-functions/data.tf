data "template_file" "json" {
  template = file("template.json.tpl")

  vars = {
    age    = 49
    eye    = "Black"
    name   = "CristoVAN"
    gender = "Male"
  }
}

data "archive_file" "json" {
  type        = local.file_ext
  output_path = "${path.module}/files/${local.object_name}.${local.file_ext}"

  source {
    content = templatefile("${path.module}/template.json.tpl", {
      age    = 49
      eye    = "Black"
      name   = "Cristovan"
      gender = "Male"
    })
    filename = "${local.object_name}.json"
  }
}
