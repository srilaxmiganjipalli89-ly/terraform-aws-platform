# Bucket is passed at init: -backend-config="bucket=<TF_STATE_BUCKET>"
key          = "platform/dev/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true
