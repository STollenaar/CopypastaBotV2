include "root" {
  path = find_in_parent_folders("root.hcl")
}

# The vault provider now talks to https://vault.home.spicedelver.me directly with
# AWS IAM auth, so the old port-forward hooks (conf/start_service.sh /
# stop_service.sh to localhost:8200) are no longer wired in.
terraform {
  extra_arguments "common_vars" {
    commands = get_terraform_commands_that_need_vars()
    arguments = [
      "-var=kubeconfig_file=${read_terragrunt_config(find_in_parent_folders("root.hcl")).locals.kubeconfig_file}"
    ]
  }
}

dependencies {
  paths = ["../iam"]
}
