# Reusable Terraform Modules with Policy-as-Code Guardrails

[![Reusable Terraform Modules with Policy-as-Code Guardrails](docs/diagrams/architecture.png)](docs/diagrams/architecture.svg)

[View SVG](docs/diagrams/architecture.svg) · [Download PNG](docs/diagrams/architecture.png) · [Edit in draw.io](docs/diagrams/architecture.drawio)

## The Business Problem

Teams need reusable network definitions and a way to reject an unsafe change before it reaches EC2.

## What Was Built

Terraform module → Pinned consumer → Pull request checks → Terraform plan. The diagram follows the implementation and verification sequence.

**Terraform source.** Review the [network module](terraform/modules/network/main.tf), the [local consumer](terraform/examples/sandbox/main.tf), and the [consumer pinned to a public commit](terraform/examples/pinned-consumer/main.tf). Set `account_id` to your sandbox account. The example uses two private subnets in Ohio and a security group with a CIDR-limited SSH rule.

## Tools Used and What They Do

| Component | Responsibility |
| --- | --- |
| Terraform module | Define reviewed network defaults. |
| Pinned consumer | Select the reviewed revision. |
| Pull request checks | Exercise policy controls. |
| Terraform plan | Inspect the proposed resources. |

## Step by Step

### Step 1 — Prepare the test

Define a module and a separate consumer for a disposable network. Pin the consumer to a reviewed revision so an upstream edit cannot silently change it.

### Step 2 — Implement the control

Submit an intentionally noncompliant fixture to the PR check. Correct the fixture and retain the original and corrected results.

### Step 3 — Verify the outcome

Generate a plan using the intended deployment role. Compare the planned scope with the isolated network before interpreting a live apply result.

## Verification Command

Run in an initialized Terraform consumer directory. Validation checks configuration syntax and consistency; inspect the OPA result and EC2 response separately.

```bash
terraform validate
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
