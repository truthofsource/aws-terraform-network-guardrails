package network

import rego.v1

managed := {"aws_vpc", "aws_subnet", "aws_security_group", "aws_vpc_security_group_ingress_rule"}
deny contains "invalid plan: expected resource_changes array" if not is_array(object.get(input, "resource_changes", null))

proposed(r) if {
	r.mode == "managed"
	is_object(r.change.after)
}

world(a) if a.cidr_ipv4 == "0.0.0.0/0"
world(a) if a.cidr_ipv6 == "::/0"
ssh(a) if a.ip_protocol == "-1"

ssh(a) if {
	a.ip_protocol in {"tcp", "6"}
	a.from_port <= 22
	a.to_port >= 22
}

deny contains sprintf("%s: public SSH", [r.address]) if {
	some r in input.resource_changes
	proposed(r)
	r.type == "aws_vpc_security_group_ingress_rule"
	world(r.change.after)
	ssh(r.change.after)
}

deny contains sprintf("%s: unknown %s", [r.address, k]) if {
	some r in input.resource_changes
	proposed(r)
	r.type == "aws_vpc_security_group_ingress_rule"
	some k in {"cidr_ipv4", "cidr_ipv6", "from_port", "to_port", "ip_protocol"}
	r.change.after_unknown[k] == true
}

deny contains sprintf("%s: missing or unknown tag %s", [r.address, k]) if {
	some r in input.resource_changes
	proposed(r)
	r.type in managed
	some k in {"Owner", "Project", "Environment"}
	not valid_tag(r, k)
}

valid_tag(r, k) if {
	is_string(r.change.after.tags[k])
	trim_space(r.change.after.tags[k]) != ""
	not r.change.after_unknown.tags[k] == true
	not r.change.after_unknown.tags == true
}
