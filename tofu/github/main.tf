locals {
  # The org's public repos. checks are the CI jobs a PR must pass before it can merge.
  repos = {
    ".github" = {
      description = "Organisation front page for AI Platform Lab"
      checks      = []
      ruleset_id  = 28929807
    }
    infra = {
      description = "Ansible playbook for the local platform VM: nginx, Keycloak, MLflow, Prometheus and Grafana"
      checks      = ["pre-commit", "gitleaks", "tofu (github)", "tofu (hetzner)"]
      ruleset_id  = 28930293
    }
    training = {
      description = "A small PyTorch model on Fashion-MNIST, logged and registered in MLflow"
      checks      = ["pre-commit", "test", "image", "gitleaks"]
      ruleset_id  = 28930138
    }
    model-service = {
      description = "FastAPI service that serves the trained model, secured with Keycloak tokens"
      checks      = ["pre-commit", "test", "image", "gitleaks"]
      ruleset_id  = 28930141
    }
    handbook = {
      description = "Architecture, security model and user guides for AI Platform Lab"
      homepage    = "https://njanagaraj-ai-platform.github.io/handbook/"
      checks      = ["pre-commit", "gitleaks", "site", "pdf"]
      ruleset_id  = 28930142
    }
  }
}

# The repos and rulesets existed before this code. With these blocks, a lost state is rebuilt by the next apply.
import {
  for_each = local.repos
  to       = github_repository.repo[each.key]
  id       = each.key
}

import {
  for_each = local.repos
  to       = github_repository_vulnerability_alerts.repo[each.key]
  id       = each.key
}

import {
  for_each = local.repos
  to       = github_repository_dependabot_security_updates.repo[each.key]
  id       = each.key
}

import {
  for_each = local.repos
  to       = github_repository_ruleset.main[each.key]
  id       = "${each.key}:${each.value.ruleset_id}"
}

resource "github_repository" "repo" {
  for_each = local.repos

  name         = each.key
  description  = each.value.description
  homepage_url = lookup(each.value, "homepage", null)
  # KICS wants every repo private. These are the platform's public repos.
  # kics-scan ignore-line
  visibility = "public"

  has_issues   = true
  has_projects = true
  has_wiki     = false

  allow_squash_merge     = true
  allow_merge_commit     = false
  allow_rebase_merge     = false
  delete_branch_on_merge = true

  security_and_analysis {
    secret_scanning {
      status = "enabled"
    }
    secret_scanning_push_protection {
      status = "enabled"
    }
  }

  # Destroying this resource would delete the repo on GitHub.
  lifecycle {
    prevent_destroy = true
  }
}

resource "github_repository_vulnerability_alerts" "repo" {
  for_each   = local.repos
  repository = github_repository.repo[each.key].name
}

resource "github_repository_dependabot_security_updates" "repo" {
  for_each   = local.repos
  repository = github_repository.repo[each.key].name
  enabled    = true
}

# Changes reach main only through a PR that passes CI. Nobody can bypass this, force-push or delete main.
resource "github_repository_ruleset" "main" {
  for_each = local.repos

  repository  = github_repository.repo[each.key].name
  name        = "Protect main"
  target      = "branch"
  enforcement = "active"

  conditions {
    ref_name {
      include = ["~DEFAULT_BRANCH"]
      exclude = []
    }
  }

  rules {
    deletion         = true
    non_fast_forward = true

    pull_request {
      allowed_merge_methods = ["merge", "squash", "rebase"]
    }

    dynamic "required_status_checks" {
      for_each = length(each.value.checks) > 0 ? [each.value.checks] : []
      content {
        dynamic "required_check" {
          for_each = required_status_checks.value
          content {
            context = required_check.value
          }
        }
      }
    }
  }
}

data "github_rest_api" "org" {
  endpoint = "orgs/njanagaraj-ai-platform"
}

# GitHub's API can't change this, only show it. An owner sets it in the org's settings. A plan warns if it's off.
check "two_factor" {
  assert {
    condition     = jsondecode(data.github_rest_api.org.body).two_factor_requirement_enabled == true
    error_message = "The org doesn't require two-factor sign-in."
  }
}
