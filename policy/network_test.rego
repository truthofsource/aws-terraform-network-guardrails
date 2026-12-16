package network_test

import data.network.deny
import rego.v1

tags := {"Owner": "engineering", "Project": "policy", "Environment": "sandbox"}
base := {"ip_protocol": "tcp", "from_port": 22, "to_port": 22, "cidr_ipv4": "10.85.1.0/24", "tags": tags}
plan(a, u) := {"resource_changes": [{"mode": "managed", "type": "aws_vpc_security_group_ingress_rule", "address": "fixture.ssh", "change": {"after": a, "after_unknown": u}}]}
test_positive if count(deny) == 0 with input as plan(base, {})
test_ipv4 if "fixture.ssh: public SSH" in deny with input as plan(object.union(base, {"cidr_ipv4": "0.0.0.0/0"}), {})
test_ipv6_range if "fixture.ssh: public SSH" in deny with input as plan(object.union(base, {"cidr_ipv6": "::/0", "from_port": 20, "to_port": 30}), {})
test_all_protocols if "fixture.ssh: public SSH" in deny with input as plan(object.union(base, {"cidr_ipv6": "::/0", "ip_protocol": "-1"}), {})
test_unknown_source if "fixture.ssh: unknown cidr_ipv4" in deny with input as plan(base, {"cidr_ipv4": true})
test_unknown_tag if "fixture.ssh: missing or unknown tag Owner" in deny with input as plan(base, {"tags": {"Owner": true}})
test_missing_tags if count(deny) == 3 with input as plan(object.remove(base, {"tags"}), {})
test_delete if count(deny) == 0 with input as plan(null, {})
test_invalid_input if count(deny) > 0 with input as {}
