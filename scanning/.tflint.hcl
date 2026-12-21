# TFLint settings used by the IaC checks workflow and for local runs:
#   tflint --init --config "$(pwd)/scanning/.tflint.hcl"
#   tflint --recursive --config "$(pwd)/scanning/.tflint.hcl"
config {
  call_module_type = "local"
}

plugin "terraform" {
  enabled = true
  preset  = "recommended"
}

plugin "azurerm" {
  enabled = true
  version = "0.33.0"
  source  = "github.com/terraform-linters/tflint-ruleset-azurerm"
}
