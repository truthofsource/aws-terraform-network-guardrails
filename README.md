# Reusable Terraform Modules with OPA Policy-as-Code Guardrails

[![Reusable Terraform Modules with OPA Policy-as-Code Guardrails](docs/diagrams/architecture.png)](docs/diagrams/architecture.svg)

[View SVG](docs/diagrams/architecture.svg) · [Download PNG](docs/diagrams/architecture.png) · [Edit in draw.io](docs/diagrams/architecture.drawio)

## The Business Problem

Teams reuse the same network module across AWS environments. A missing owner tag makes it hard to trace a resource, and a single unrestricted rule can expose SSH to the internet. Open Policy Agent (OPA) checks the Terraform plan for both problems before review.

## What Was Built

The original pull-request checks evaluated a plan generated with a mock provider. Later, the operator generated and reviewed a plan with AWS credentials. The two plans provide different evidence.

**Terraform source.** Review the [network module](terraform/modules/network/main.tf), the [local consumer](terraform/examples/sandbox/main.tf), and the [consumer pinned to a public commit](terraform/examples/pinned-consumer/main.tf). Set `account_id` to your sandbox account. The example uses two private subnets in Ohio and a security group with a CIDR-limited SSH rule.

## Tools Used and What They Do

| Component | Responsibility |
| --- | --- |
| Terraform module | Define reviewed network defaults. |
| Pinned consumer | Select the reviewed revision. |
| Open Policy Agent (OPA) | Evaluate the Terraform plan and report violations before approval. |
| Rego | Define the required tags and SSH restrictions. The nine tests cover allowed and rejected inputs. |
| Terraform plan | Inspect the proposed resources. |

## Step by Step

### Step 1 — Prepare the test

Define a module and a separate consumer for a disposable network. Pin the consumer to a reviewed revision so an upstream edit cannot silently change it.

### Step 2 — Check the Terraform plan with OPA

Run the [OPA policy tests](policy/network_test.rego) to compare a permitted configuration with rejected inputs. The [policy](policy/network.rego) checks proposed network resources for required tags and rejects public SSH on standalone ingress rules. Run it against the plan before approval. A direct Terraform apply does not run OPA automatically.

### Step 3 — Verify the outcome

Generate a plan using the intended deployment role. Compare the planned scope with the isolated network before interpreting a live apply result.

## Verification Command

From the repository root, run the policy tests with OPA 1.x, then initialize and validate the local Terraform example. These checks require no AWS session. The original pull-request workflow evaluated a mock plan. This repository provides the policy and tests for local use.

```bash
opa test policy -v
terraform -chdir=terraform/examples/sandbox init -backend=false
terraform -chdir=terraform/examples/sandbox validate
```

To check an authorized sandbox plan, set `TF_VAR_account_id` to the intended sandbox account. From the repository root, run the following Bash commands with Terraform, AWS credentials and OPA available. The Bash block stops if the plan fails and checks the JSON stream directly with OPA. A denial or a command failure returns a nonzero exit code. The saved Terraform plan can contain sensitive values. Keep it private.

```bash
(
  set -e -o pipefail
  terraform -chdir=terraform/examples/sandbox plan -out=review.tfplan
  terraform -chdir=terraform/examples/sandbox show -json review.tfplan |
    opa eval --fail-defined --stdin-input -d policy 'data.network.deny[_]'
)
```

## Proof It Works

The PR guardrail and pinned consumer were verified, and two authenticated plans each proposed five creations. Both live applies stopped at VPC creation.

OPA passed the second authenticated plan, but EC2 returned VpcLimitExceeded. All five permitted regional VPC slots were occupied and the exercise state was empty. No new VPC, subnet or security rule was available for a runtime test.

## Troubleshooting Lessons

Policy acceptance, plan success and AWS provisioning are different results. Check EC2 and state before attempting another apply.

## Scope and Closeout

The first apply was blocked under the role's project-tag condition. A later attempt using the new role reached the regional VPC quota. The fixture never produced a running network.

## Scaling and Tradeoffs

Pinned module versions make changes reviewable but leave older consumers behind. Give owners a way to discover affected versions and schedule upgrades.

Test module releases against small, representative consumers with different tag policies, permissions and quota usage. Track each consumer's selected version.

## Before Production

The live network was never created. Before production use, complete an authorized isolated apply, read back the network controls, test allowed and denied paths, and verify teardown.

## Cost and Cleanup

Retire the dedicated deployment role and reconcile the planned resources against AWS. Keep shared VPN infrastructure outside the cleanup scope.
