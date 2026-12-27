# Values for the PROD environment. Only what differs between dev and prod is here.

locals {
  env                 = "prod"
  resource_group_name = "rg-security-prod"
  tags                = { env = local.env, cost-center = "devops", purpose = "security-demo" }
}
