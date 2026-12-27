# Values for the DEV environment. Only what differs between dev and prod is here.

locals {
  env                 = "dev"
  resource_group_name = "rg-security-demo"
  tags                = { env = local.env, cost-center = "devops", purpose = "security-demo" }
}
