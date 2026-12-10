# Bucket is passed at init: -backend-config="bucket=<TF_STATE_BUCKET>"
key          = "platform/staging/terraform.tfstate"
region       = "us-east-1"
encrypt      = true
use_lockfile = true
