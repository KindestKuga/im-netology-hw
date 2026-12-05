locals {
  vm_web_name = "${var.vm_project}-${var.vm_environment}-${var.vm_purpose}-${var.vm_web_role}"
  vm_db_name  = "${var.vm_project}-${var.vm_environment}-${var.vm_purpose}-${var.vm_db_role}"
}
