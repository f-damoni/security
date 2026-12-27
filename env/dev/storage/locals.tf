# Values for the DEV environment. Only what differs between dev and prod is here.

locals {
  env                 = "dev"
  resource_group_name = "rg-security-demo"
  # managed-by: shows in the portal that this is changed only through Terraform.
  tags = { env = local.env, cost-center = "devops", purpose = "security-demo", managed-by = "terraform", owner = "devops" }
}
