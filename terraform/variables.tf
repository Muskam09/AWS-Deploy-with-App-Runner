variable "db_name" {
  type        = string
  description = "Name for DB"
  sensitive = true
}

variable "db_username" {
  type        = string
  description = "Username for DB "
  sensitive = true
}

variable "db_password" {
  type        = string
  description = "Password for DB"
  sensitive = true
}
