resource "aws_db_subnet_group" "default" {
  name        = "main"
  description = "Private subnets for RDS MySQL"
  subnet_ids  = [aws_subnet.this["pvt_a"].id, aws_subnet.this["pvt_b"].id]

  tags = merge(local.common_tags, { Name = "DB subnet group" })
}

resource "aws_db_instance" "web" {
  identifier                  = "terraform-mysql"
  db_name                     = "mydb"
  engine                      = "mysql"
  engine_version              = "8.4"
  instance_class              = "db.t4g.micro"
  parameter_group_name        = "default.mysql8.4"
  allocated_storage           = 20
  max_allocated_storage       = 100
  storage_type                = "gp3"
  storage_encrypted           = true
  username                    = "admin"
  manage_master_user_password = true

  db_subnet_group_name   = aws_db_subnet_group.default.name
  vpc_security_group_ids = [aws_security_group.db.id]
  publicly_accessible    = false
  multi_az               = false

  backup_retention_period    = 7
  auto_minor_version_upgrade = true
  skip_final_snapshot        = true
  deletion_protection        = false

  tags = merge(local.common_tags, { Name = "MySQL Web DB" })
}
