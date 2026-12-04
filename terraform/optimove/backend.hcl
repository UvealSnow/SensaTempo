# Where optimove's state lives. In another AWS account: point bucket at a state bucket there
# (created by hand, like the SensaTempo one) and run `pnpm tf:optimove:init -migrate-state`.
bucket       = "sensatempo-tfstate-221135164152"
key          = "optimove/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true
