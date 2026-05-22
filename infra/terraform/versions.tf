terraform {
  required_version = ">= 1.6.0"

  required_providers {
    hcloud = {
      source  = "hetznercloud/hcloud"
      version = "~> 1.48"
    }
  }

  # Local state by design: this is an ephemeral learning stack that is
  # created and `terraform destroy`-ed every session. No team, no shared
  # state, no need for a remote backend. If you ever keep the stack alive
  # across machines, switch to an S3/R2 backend here.
}

provider "hcloud" {
  token = var.hcloud_token
}
