# prod (not in use)

Reserved for a future production environment. The live site currently runs from
`../dev`. To create prod later, copy the `.tf` files from `../dev`, then change
`environment`, `domain_name`, `bucket_name`, `deploy_role_name` and the backend
`key` (for example `environments/prod/terraform.tfstate`).
